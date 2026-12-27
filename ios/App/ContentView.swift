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
    @State private var explain: Explain?
    @State private var warnings: [WarningItem] = []   // Flood Tide and Rising Tide share one screen (web v=208)
    @State private var surgeShut: () -> Void = {}
    @State private var surgeBeach: String?   // the beach Flood Tide covers, so its data credit shows
    @State private var floodAlerts = UserDefaults.standard.bool(forKey: FloodMonitor.enabledKey)
    @State private var floodShownFor: String?   // the beach whose rising tide already warned this session
    @State private var picker = false
    @State private var water = false
    @State private var waterShut: (() -> Void)?
    @State private var showSafety = Legal.agreed && !UserDefaults.standard.bool(forKey: "seenSafety")
    @State private var showTerms = !Legal.agreed

    var body: some View {
        ScrollView {
            if let f = store.forecast {
                VStack(alignment: .leading, spacing: 14) {
                    // ☰ menu, top left as on the web: Data & safety, Sea Sense for schools, units, counts, terms.
                    Button { showSafety = true } label: {
                        Image(systemName: "line.3.horizontal").font(.title2.bold()).foregroundStyle(Theme.navy).padding(.vertical, 4)
                    }
                    .accessibilityLabel("Menu")
                    header(f)
                    intensity(f)
                    timeRow(f)
                    // The 3D scene from the bundled web app; the native badges below stay as a fallback for VoiceOver users.
                    SceneWebView(beach: f.beach, shown: Calendar.current.isDate(shown, equalTo: Date(), toGranularity: .hour) ? nil : shown) { key in
                        explain = Explain(rawValue: key)
                    } onWater: { water = true }
                    .id(f.beach)
                    .aspectRatio(1 / 1.08, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityHidden(true)
                    elements(f).accessibilityElement(children: .contain).frame(height: 0).opacity(0)
                    MapStrip(beach: f.beach, facing: f.facesDeg)   // every 3D forecast has its map (William)
                    SeaOverviewCard(forecast: f, shown: shown)
                    RiskAwarenessCard(forecast: f, shown: shown)   // its disclaimer replaces the old one-line note
                    floodToggle
                    ForEach(f.credits, id: \.self) { Text($0).font(.caption2) }
                    if surgeBeach == f.beach { Text(Surge.credit).font(.caption2) }   // Environment Agency licence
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
        // A beach counts once its forecast has been on screen for 5 seconds (web countBeach), so being moved on to the
        // nearest beach doesn't count two.
        .task(id: store.beach) {
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled, let n = store.forecast?.name { Counts.count("Beach", n) }
        }
        .onChange(of: phase) { old, p in
            if p == .active { shown = Date(); if !showSafety { Counts.visit() }; Task { await store.refresh(); await checkSurge() }; Task { await subscription.loadProducts() } }
            if old == .background, p != .background { openNearest() }   // opened again after being away
        }
        .onAppear { openNearest() }
        .sheet(isPresented: $paywall) { PaywallView() }
        // Terms first, then the safety notice (which starts the visit count and the location question).
        .fullScreenCover(isPresented: $showTerms, onDismiss: { if !UserDefaults.standard.bool(forKey: "seenSafety") { showSafety = true } }) {
            AgreementView(emergency: store.forecast?.emergency ?? "call 999 and ask for the Coastguard") { showTerms = false }
        }
        .sheet(isPresented: $water) { if let f = store.forecast { WaterQualityView(forecast: f).presentationDetents([.medium, .large]) } }
        .sheet(isPresented: $picker) { BeachPicker(current: store.beach) { key in Task { await store.select(key) } } }
        .fullScreenCover(isPresented: Binding(get: { !warnings.isEmpty }, set: { if !$0 { warnings = [] } })) {
            FloodWarningView(items: warnings) { surgeShut(); surgeShut = {}; waterShut?(); waterShut = nil }
        }
        .onAppear { FloodMonitor.shared.onWarning = { show(.init(kind: .rising, text: FloodWarning.text(at: nil))) } }
        .onChange(of: store.forecast?.generatedAt) { _, _ in Task { await checkSelectedBeach() } }
        .sheet(item: $explain) { e in
            if let f = store.forecast { ExplainView(text: text(e, f), caveat: caveat(e, f)).presentationDetents([.medium]) }
        }
        .sheet(isPresented: $showSafety, onDismiss: { UserDefaults.standard.set(true, forKey: "seenSafety"); Counts.visit(); NearestBeach.shared.askPermission { key in Task { await store.select(key) } } }) {
            SafetyView(emergency: store.forecast?.emergencyLine, streamsLine: store.forecast.flatMap(SafetyView.streamsLine), store: store).presentationDetents([.medium, .large])
        }
    }

    // A cut-off beach selected while its tide is rising: the same warning (William, 23 Dec 2026).
    private func checkSelectedBeach() async {
        await checkSurge()
        await checkWater()
        guard let f = store.forecast, let lat = f.lat, let lon = f.lon, floodShownFor != f.beach,
              f.levelDatum == "chart datum", f.tide(at: Date())?.rising == true else { return }
        var tiles: [FloodTile] = []
        for k in FloodTile.keys(around: lat, lon) {
            if let (d, r) = try? await URLSession.shared.data(from: FloodMonitor.tilesURL.appendingPathComponent(k + ".json")),
               (r as? HTTPURLResponse)?.statusCode == 200, let t = try? FloodTile(json: d) { tiles.append(t) }
        }
        if FloodPlaces.contains(lat: lat, lon: lon, in: tiles) { floodShownFor = f.beach; show(.init(kind: .rising, text: FloodWarning.text(at: f.name))) }
    }

    /// Water Quality (web waterWarn, rulebook Q8): the Risk Awareness line for the selected beach, now. So it doesn't nag: once
    /// closed it stays away for a day unless another release starts, or a week when the only reason is the yearly Poor rating.
    private func checkWater() async {
        guard let f = store.forecast, !warnings.contains(where: { $0.kind == .water }) else { return }
        let ws = WaterStore.shared
        await ws.load(f)
        guard let text = ws.risk(at: Date(), f) else { return }
        var id = 0.0
        switch ws.live {
        case .releases(let at, let l)?:
            id = l.filter { [.now, .recent].contains($0.state(at)) }.map { ($0.start ?? $0.since ?? $0.end ?? .distantPast).timeIntervalSince1970 }.max() ?? 0
        case .advisories(_, _, let p)?: id = p.contains(where: \.on) ? 1 : 0
        default: break
        }
        let key = "tc-warn-water-" + f.beach
        if let was = UserDefaults.standard.dictionary(forKey: key), let wid = was["id"] as? Double, let t = was["t"] as? Double,
           id <= wid, Date().timeIntervalSince1970 - t < (id > 0 ? 86400 : 7 * 86400) { return }
        waterShut = { UserDefaults.standard.set(["id": id, "t": Date().timeIntervalSince1970], forKey: key) }
        show(.init(kind: .water, text: text + "."))
    }

    /// Once each time the app is opened: the beach nearest the phone, if location is allowed (web NEAR, v=226).
    private func openNearest() {
        NearestBeach.shared.pick { key in Task { await store.select(key) } }
    }

    /// A warning that comes while the screen is open joins it, so nobody closes a stack of screens.
    private func show(_ w: WarningItem) { if !warnings.contains(where: { $0.kind == w.kind }) { warnings.append(w) } }

    /// Flood Tide (storm surge) for the selected beach (rulebook T6; web surgeWarn): an Environment Agency flood warning in one of
    /// its areas leads; otherwise William's four-part combination around high water. Once closed, the same warning stays away
    /// for 12 hours (official) or the rest of that high water (7 hours).
    private func checkSurge() async {
        guard let f = store.forecast, !warnings.contains(where: { $0.kind == .surge }),
              let (ld, _) = try? await URLSession.shared.data(from: FloodMonitor.tilesURL.appendingPathComponent("surge.json")),
              let lim = (try? Surge.limits(json: ld))?[f.beach] else { return }
        surgeBeach = f.beach
        var w: Surge.Warning? = nil
        if !lim.areas.isEmpty, let (d, _) = try? await URLSession.shared.data(from: Surge.officialURL),
           let o = try? Surge.official(json: d, areas: lim.areas) { w = Surge.warning(official: o, place: f.name) }
        if w == nil, let hw = f.surgeHighWater(lim) { w = Surge.warning(highWater: hw.t, forecast: f) }
        guard let w else { return }
        let key = "tc-warn-surge-" + f.beach
        if let was = UserDefaults.standard.dictionary(forKey: key), was["id"] as? String == w.id,
           let t = was["t"] as? Double, Date().timeIntervalSince1970 - t < w.quiet { return }
        surgeShut = { UserDefaults.standard.set(["id": w.id, "t": Date().timeIntervalSince1970], forKey: key) }
        show(.init(kind: .surge, text: w.text))
    }

    private var floodToggle: some View {
        Toggle(isOn: $floodAlerts) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Flood Tide alerts").bold()
                Text("Warns you in bays and by cliffs while the tide is rising, even with the app closed. Needs your location set to Always. To get the tide, an approximate position (about 1.5 by 2km) is sent to the Copernicus Marine Service.")
                    .font(.footnote)
            }
        }
        .tint(Theme.navy)
        .onChange(of: floodAlerts) { _, on in on ? FloodMonitor.shared.turnOn() : FloodMonitor.shared.turnOff() }
    }

    // Header: place, air temperature, water temperature (the day's coldest), today's tide times.
    private func header(_ f: Forecast) -> some View {
        let h = f.conditions(at: shown)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                // Tap the place to search for another beach (as the web app's search box).
                Button { picker = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass").font(.headline)
                        Text(f.name).font(.title.bold())
                    }
                }
                .accessibilityLabel("Location: \(f.name). Search for a beach")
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
        guard next >= Date().addingTimeInterval(-3600), Access.inRange(next) else { return }
        if Access.canView(next, subscribed: subscription.isSubscribed) { shown = next } else { paywall = true }
    }

    // The four elements in their own colours, laid out like the eye-view scene: Streams strip at the top,
    // Wind and Swell in the middle, the flat compass strip, then the Tide strip along the bottom.
    private func elements(_ f: Forecast) -> some View {
        let h = f.conditions(at: shown)
        return VStack(spacing: 10) {
            if let s = f.stream(at: shown) {
                box(Theme.stream, Theme.navy, "Streams", explain: .streams,
                    "flowing \(f.streamDirection(s))" + (f.streamStage(at: shown).map { $0 == .slack ? " · slack water" : ", \($0.words)" } ?? "") + " · slack in \(Units.duration(s.slackAt.timeIntervalSince(shown)))")   // never a speed (rulebook P15)
            }
            // Wind and Swell: two round badges the same size and text style, each with an arrowhead the way it travels
            // (William, 21 Dec 2026). Tap to explain the numbers.
            HStack(spacing: 56) {
                Button { explain = .wind } label: {
                    ElementBadge(name: "Wind", lines: windLines(h), fill: Theme.wind, rim: Theme.navy, ink: Theme.navy,
                                 travelling: h?.windKmh != nil ? h?.windFromDeg : nil, facing: f.facesDeg)
                }
                Button { explain = .swell } label: {
                    ElementBadge(name: "Swell", lines: swellLines(h), fill: Theme.swell, rim: .white, ink: .white,
                                 travelling: h?.waveMaxM != nil ? h?.waveFromDeg : nil, facing: f.facesDeg)
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 30)
            CompassStrip(facing: f.facesDeg)
            if let t = f.tide(at: shown) {
                box(Theme.tide, Theme.navy, "Tide", explain: .tide,
                    "\(t.rising ? "rising" : "falling") · \(t.rising ? "High" : "Low") in \(Units.duration(t.next.t.timeIntervalSince(shown)))"
                    + (t.toGoM.map { " · sea will \(t.rising ? "rise" : "fall") \(Units.metres($0))" } ?? ""))
            }
        }
    }

    // "12-18" over "kn" (gusts after the dash when stronger), as on the web app's badge. Knots (William, 23 Dec 2026).
    private func windLines(_ h: HourlyConditions?) -> [String] {
        guard let k = h?.windKmh else { return ["–"] }
        let a = Units.knotsValue(fromKmh: k), g = h?.gustKmh.map { Units.knotsValue(fromKmh: $0) }
        return [g.map { $0 > a ? "\(a)-\($0)" : "\(a)" } ?? "\(a)", "kn"]
    }

    // Just the numbers, "<1.5m" then "@6s": "<" = up to (William, 24 Dec 2026; was "1.5m"); the explanation says what they mean.
    private func swellLines(_ h: HourlyConditions?) -> [String] {
        guard let x = h?.waveMaxM else { return ["–"] }
        return ["<" + Units.waves(x)] + (h?.wavePeriodS.map { ["@" + Units.seconds($0)] } ?? [])
    }

    private func windText(_ f: Forecast) -> String {
        guard let h = f.conditions(at: shown), let k = h.windKmh else { return "No wind forecast for this time." }
        var t = "The Wind badge reads \(windLines(h).joined(separator: " ")): the wind is averaging \(Units.windDetail(fromKmh: k))"
        if let g = h.gustKmh, Units.knotsValue(fromKmh: g) > Units.knotsValue(fromKmh: k) { t += " with gusts up to \(Units.windDetail(fromKmh: g))" }
        t += ". The arrowhead points the way the wind is blowing"
        if let d = h.windFromDeg { t += " (from the \(Units.compass(d)))" }
        return t + "."
    }

    private func swellText(_ f: Forecast) -> String {
        guard let h = f.conditions(at: shown), let x = h.waveMaxM else { return "No wave forecast for this time." }
        var t = "The Swell badge reads \(swellLines(h).joined(separator: " ")), where < means \"up to\": the largest waves you're likely to meet are up to \(Units.waves(x)) high"
        if let p = h.wavePeriodS { t += ", and a wave arrives every \(Int(p.rounded())) seconds (the period)" }
        t += "."
        if let typ = h.waveSigM { t += " Most waves are around \(Units.typicalWaves(typ)), but every so often a bigger one comes through. Plan for the biggest, not the average." }
        if let pd = h.wavePeriodS {
            // Same as the web app (v=166): deep-water spacing 1.56 T²; swell (group) speed 0.78 T m/s.
            let p = pd.rounded()
            t += "\n\nOut in deep water, waves with a \(Int(p))s period are about \(Int((1.56 * p * p).rounded()))m apart. The swell travels at about \(Units.kmh(0.78 * p * 3.6)), and slows down as the water gets shallower closer to the shore.\n\n"
        } else { t += " " }
        t += "The arrowhead points the way the swell is travelling"
        if let d = h.waveFromDeg { t += " (coming from the \(Units.compass(d)))" }
        return t + "."
    }

    private func text(_ e: Explain, _ f: Forecast) -> String {
        switch e {
        case .wind: return windText(f)
        case .swell: return swellText(f)
        case .streams:
            guard let s = f.stream(at: shown) else { return "No stream forecast for this time." }
            let stage = f.streamStage(at: shown)
            let now = stage == .slack ? "It's slack water: the stream is at its slowest as it turns." : "The stream is flowing \(f.streamDirection(s))" + (stage.map { ", \($0.words)" } ?? "") + "."
            return now + " Through each run it goes slack water, speeding up, at max speed, slowing down, then slack water again as it turns. Slack water is short on strong springs, sometimes just 5 minutes, and lasts longer on weak neaps, sometimes around 45 minutes.\n\nTip: the stream is usually weaker in the shallow water close to the shore, and stronger further out in deeper water.\n\nThe next slack water is at \(Units.clock(s.slackAt, in: f.zone)), in \(Units.duration(s.slackAt.timeIntervalSince(shown))), then it turns \(s.towardsLeft ? f.streams?.right ?? "" : f.streams?.left ?? "")."
        case .tide:
            guard let t = f.tide(at: shown) else { return "No tide forecast for this time." }
            return "The tide is \(t.rising ? "rising" : "falling"). \(t.rising ? "High" : "Low") water is at \(Units.clock(t.next.t, in: f.zone)) (\(Units.metres(t.next.heightM)) above chart datum)" + (t.toGoM.map { ", so the sea will \(t.rising ? "rise" : "fall") about \(Units.metres($0)) from now." } ?? ".")
        }
    }

    // Why the sea may differ from the forecast, at the bottom of every pop-up (rulebook P14).
    private func caveat(_ e: Explain, _ f: Forecast) -> String? {
        switch e {
        case .wind: return Caveat.wind
        case .swell: return Caveat.swell
        case .streams: return f.streamCaveat(at: shown)
        case .tide: return f.tideCaveat
        }
    }

    private func box(_ fill: Color, _ ink: Color, _ name: String, explain e: Explain, _ text: String) -> some View {
        Button { explain = e } label: { boxLabel(fill, ink, name, text) }.buttonStyle(.plain)
    }

    private func boxLabel(_ fill: Color, _ ink: Color, _ name: String, _ text: String) -> some View {
        (Text(name).bold().underline(pattern: .dot) + Text(" " + text))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(fill, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.navy, lineWidth: 1))
            .foregroundStyle(ink)
    }
}

/// Flat compass strip: the bearings you see from the beach, from 90° to your left to 90° to your right
/// (looking out to sea, `facing` in the middle), with N, NE, E, SE, S, SW, W, NW and a tick every 5°.
struct CompassStrip: View {
    let facing: Double
    private let points = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

    var body: some View {
        GeometryReader { g in
            // A tick on every whole 5° bearing, labels on the 8 points (as the web app, v=193), whatever way the beach faces.
            ForEach(0..<72, id: \.self) { i in
                let bearing = Double(i) * 5
                let off = (bearing - facing + 540).truncatingRemainder(dividingBy: 360) - 180   // -180...180, 0 = straight out
                if abs(off) <= 90 {
                    let x = g.size.width * (off + 90) / 180
                    if i % 9 == 0 {
                        Text(points[i / 9]).font(.caption.bold()).position(x: x, y: g.size.height / 2)
                    } else {
                        Rectangle().frame(width: 1, height: i % 3 == 0 ? 7 : 4).position(x: x, y: g.size.height / 2)
                    }
                }
            }
        }
        .frame(height: 22)
        .foregroundStyle(Theme.navy)
        .accessibilityLabel("Looking out to sea towards \(Units.compass(facing))")
    }
}

enum Explain: String, Identifiable { case streams, wind, swell, tide; var id: Self { self } }

struct ExplainView: View {
    @Environment(\.dismiss) private var dismiss
    let text: String
    let caveat: String?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(text)
                if let c = caveat { Text(c).font(.footnote).padding(.top, 8) }   // P14 note, always last
            }
            .padding().padding(.top, 40).frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .closeBox { dismiss() }
    }
}

/// First-open safety notice (was a system alert, which can't have the X box).
struct SafetyView: View {
    @Environment(\.dismiss) private var dismiss
    var emergency: String? = nil
    /// The beach's tidal stream accuracy note (or why none are shown), as in the web app's Data & safety page.
    var streamsLine: String? = nil
    @State private var countOn = Counts.on
    @State private var units = UserDefaults.standard.string(forKey: "tc-units") ?? "auto"
    @State private var seaSense = false
    var store: ForecastStore? = nil

    static func streamsLine(_ f: Forecast) -> String? {
        if f.streams == nil { return f.noStreams.map { "Tidal streams: \($0)" } }
        return f.streams?.note.map { "Accuracy: \($0)" }
    }

    var body: some View {
        // Scrolls (longer text on some beaches) and always opens at the top (web v=184).
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Before you go").font(.title2.bold())
                Text("3D Beach Forecast shows forecast conditions. It never tells you to go or not to go. Check conditions on the beach and decide for yourself.")
                if let s = streamsLine { Text(s).font(.subheadline) }
                if let e = emergency { Text(e).bold() }   // by country (web app SOS)
                Text("Visitor counts").font(.headline)
                Text(Counts.note)
                Text(Counts.noteMore).font(.subheadline)
                Picker("Units", selection: $units) {
                    Text("Beach's country").tag("auto"); Text("Metric (m, °C)").tag("metric"); Text("Imperial (ft, °F)").tag("imperial")
                }
                .tint(Theme.navy)
                .onChange(of: units) { _, v in UserDefaults.standard.set(v, forKey: "tc-units"); ForecastStore.applyUnits(store?.forecast) }
                // Sea Sense lives in the menu only (William, 26 Dec 2026: the navy bar at the top came out of the web app too).
                Button { seaSense = true } label: {
                    HStack { Text("Sea Sense for schools").bold(); Spacer(); Image(systemName: "chevron.right") }
                }
                Link("Terms of use", destination: Legal.terms).bold()
                Link("Privacy policy", destination: Legal.privacy).bold()
                Toggle("Count my visits", isOn: $countOn).tint(Theme.navy).onChange(of: countOn) { _, v in Counts.on = v }
                Button { dismiss() } label: {
                    Text("OK").bold().frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                }
            }
            .padding().padding(.top, 40)
        }
        .foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .closeBox { dismiss() }
        .fullScreenCover(isPresented: $seaSense) { SeaSenseView() }
    }
}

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

    var body: some View {
        let reach = radius * 1.75
        ZStack {
            BadgeShape(radius: radius, reach: reach, angle: angle).fill(fill)
            BadgeShape(radius: radius, reach: reach, angle: angle).stroke(rim, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
            VStack(spacing: 1) {
                Text(name).bold().underline(pattern: .dot)
                ForEach(lines, id: \.self) { Text($0) }
            }
            .font(.system(size: 15))
            .foregroundStyle(ink)
        }
        .frame(width: reach * 2, height: reach * 2)
        .frame(width: radius * 2 + 12, height: radius * 2 + 12)   // the arrow may reach past the layout box
        .accessibilityElement(children: .combine)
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
