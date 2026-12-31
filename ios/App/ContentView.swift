import SwiftUI
import UIKit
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
    /// True until the person steps the time: the shown time then moves on with the clock while the app stays open.
    @State private var followNow = true
    @State private var paywall = false
    @State private var explain: Explain?
    @State private var warnings: [WarningItem] = []   // Flood Tide and Rising Tide share one screen (web v=208)
    @State private var surgeShut: () -> Void = {}
    @State private var surgeBeach: String?   // the beach Flood Tide covers, so its data credit shows
    @State private var floodAlerts = UserDefaults.standard.bool(forKey: FloodMonitor.enabledKey)
    @State private var floodProblem: String?   // why alerts can't work (location Never, While Using, notifications off)
    @State private var floodShownFor: String?   // the beach whose rising tide already warned this session
    @State private var picker = false
    @State private var timePicker = false
    @State private var pageHeight: CGFloat = 0
    @State private var menuOpen = false
    @State private var webPage: String?
    @State private var seaSense = false
    @State private var sceneWidth: CGFloat = 0
    @State private var reading: Reading?
    @State private var pages: InfoPages?
    @State private var ask = PageAsk()
    @State private var rowBottom: CGFloat = 0   // the date and time row's lower edge, where a pop-up starts
    @State private var water = false
    @State private var waterShut: (() -> Void)?
    @State private var showSettings = false
    @State private var menuClosedAt = Date.distantPast
    @State private var showSafety = Legal.agreed && !UserDefaults.standard.bool(forKey: "seenSafety")
    @State private var showTerms = !Legal.agreed

    /// A header fact's pop-up for the time shown; the Weather one can open the others (web openFact).
    private func factReading(_ key: String, _ f: Forecast) -> Reading {
        let t = followNow ? Date() : shown, day = Readings.dayWord(t, f).dropLast(2)
        var r = Reading(title: Readings.factNames[key] ?? "", when: (key == "water" || key == "uv" ? day + ", " + DateTimeRow.day(t, f.zone) : DateTimeRow.day(t, f.zone) + ", " + Units.clock(t, in: f.zone)) + " at " + f.name,
                        paragraphs: Readings.lead(Readings.fact(key, f, now: t, atNow: followNow)))
        if key == "weather" { r.more = { factReading($0, f) } }
        return r
    }

    /// The Weather, Tide, Streams, Wind and Swell pop-ups start just under the date and time row, which stays in use: changing it
    /// updates the open one (William, 30 Dec 2026).
    @ViewBuilder private var infoBox: some View {
        if let p = pages {
            InfoPagesView(pages: p) { pages = nil }
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 20, topTrailingRadius: 20))
                .shadow(color: Theme.navy.opacity(0.35), radius: 8, y: -2)
                .padding(.top, rowBottom + 12)
                .ignoresSafeArea(edges: .bottom)
                .transition(.move(edge: .bottom))
        }
    }

    /// Asks the page for the open pop-up again, for the new time or forecast.
    private func again() { if let p = pages { ask = PageAsk(key: p.first, n: ask.n + 1) } }

    var body: some View {
        ScrollViewReader { scroller in
            page
                .scrollDisabled(pages != nil)
                .onPreferenceChange(RowBottom.self) { rowBottom = $0 }
                .overlay(alignment: .top) { infoBox }
                .coordinateSpace(name: "screen")
                .onChange(of: pages == nil) { _, shut in if !shut { scroller.scrollTo("top", anchor: .top) } }   // the row into view
        }
        .onChange(of: shown) { _, _ in again() }
        .onChange(of: followNow) { _, _ in again() }
        .onChange(of: store.forecast?.generatedAt) { _, _ in again() }
        .onChange(of: store.beach) { _, _ in pages = nil }
        .onChange(of: menuOpen) { _, open in if open { pages = nil } }
    }

    private var page: some View {
        ScrollView {
            if let f = store.forecast, f.hours.last.map({ $0.t > Date() }) ?? false {
                VStack(alignment: .leading, spacing: 14) {
                    // The top laid out as the web app (William, 30 Dec 2026): the location box and ☰,
                    // the date and time, then the Sea State Overview with the weather.
                    VStack(alignment: .leading, spacing: 0) {
                        Color.clear.frame(height: 0).id("top")
                        TopBar(f: f, search: { picker = true }) {   // the page's tap-to-close fires first on the same tap, so a tap that just closed it doesn't reopen it
                            if Date().timeIntervalSince(menuClosedAt) > 0.4 { withAnimation(.easeOut(duration: 0.15)) { menuOpen.toggle() } }
                        }.padding(.bottom, 12)
                            .overlay(alignment: .topTrailing) {   // the web app's drop-down menu, under the ☰
                                if menuOpen {
                                    MenuCard { key in
                                        menuOpen = false
                                        switch key {
                                        case "schools": seaSense = true
                                        case "settings": showSettings = true
                                        default: webPage = key
                                        }
                                    }
                                    .offset(x: 4, y: 48)
                                    .transition(.opacity)
                                }
                            }
                            .zIndex(5)
                        if let e = store.error {   // a saved copy is on screen
                            Label(e, systemImage: "wifi.slash").font(.footnote.bold()).padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
                                .padding(.bottom, 10)
                        }
                        let top = followNow ? Date() : shown
                        DateTimeRow(f: f, shown: shown, atNow: followNow, lastHour: lastHour(f), step: { step($0, f) }, pick: { timePicker = true }) {
                            shown = Date(); followNow = true
                        }
                        .background(GeometryReader { g in Color.clear.preference(key: RowBottom.self, value: g.frame(in: .named("screen")).maxY) })
                        SeaOverviewCard(forecast: f, shown: top) { ask = PageAsk(key: "weather", n: ask.n + 1) }.padding(.top, 14)
                    }
                    // The 3D scene, its map and Risk Awareness are the bundled web app's own, so they match
                    // the web exactly (William, 27 Dec 2026: "identical to the web app"); the page reports its height. The
                    // native badges stay as a fallback for VoiceOver users.
                    Color.clear.aspectRatio(1 / 1.08, contentMode: .fit)
                        .padding(.bottom, max(SceneWebView.mapHeight, pageHeight - sceneWidth * 1.08))
                        .background(GeometryReader { g in Color.clear.onAppear { sceneWidth = g.size.width }.onChange(of: g.size.width) { _, w in sceneWidth = w } })
                        .overlay(alignment: .top) {
                            SceneWebView(beach: f.beach, shown: followNow ? nil : shown, forecast: f, ask: ask) { key in
                                if pages != nil { return }   // the open box stays as it was
                                if key == "weather" { reading = factReading(key, f) } else { explain = Explain(rawValue: key) }
                            } onRead: { reading = $0 } onPages: { pages = $0 } onWater: { water = true } onHeight: { pageHeight = $0 }
                            .id(f.beach)
                            // While the ☰ menu is open, a clear layer over the scene catches the tap (the web view
                            // would take it otherwise) and closes the menu.
                            if menuOpen {
                                Color.white.opacity(0.001)
                                    .onTapGesture { withAnimation(.easeOut(duration: 0.15)) { menuOpen = false } }
                            }
                        }
                    elements(f).accessibilityElement(children: .contain).frame(height: 0).opacity(0)
                    floodToggle
                    ForEach(f.credits, id: \.self) { Text($0).font(.caption2) }
                    if surgeBeach == f.beach { Text(Surge.credit).font(.caption2) }   // Environment Agency licence
                }
                .padding()
            } else if store.loading {
                ProgressView().padding(.top, 80).frame(maxWidth: .infinity)
            } else {
                // No forecast to show (no signal and nothing saved, or the saved one has run out): never a dead end,
                // the menu and the beach search stay (beta check, 27 Dec 2026).
                VStack(alignment: .leading, spacing: 20) {
                    menuButton
                    Text(store.forecast == nil ? (store.error ?? "No forecast yet.")
                         : "The saved forecast for \(store.forecast?.name ?? "this beach") has run out. Check your signal, then pull down to try again.")
                    Button { picker = true } label: { Label("Choose another beach", systemImage: "magnifyingglass").foregroundStyle(.white) }
                        .bold().buttonStyle(.borderedProminent).tint(Theme.navy)
                }
                .padding()
                .padding(.top, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .foregroundStyle(Theme.navy)
        .background(Theme.tideSchoolYellow.ignoresSafeArea())
        .simultaneousGesture(TapGesture().onEnded { if menuOpen { menuOpen = false; menuClosedAt = Date() } }, including: menuOpen ? .all : .subviews)
        .refreshable { await store.refresh() }
        .task { UserDefaults(suiteName: ForecastClient.appGroup)?.set(Favourites.all, forKey: Favourites.key); await store.refresh() }
        // A beach counts once its forecast has been on screen for 5 seconds (web countBeach), so being moved on to the
        // nearest beach doesn't count two.
        .task(id: store.beach) {
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled, let n = store.forecast?.name { Counts.count("Beach", n); Recent.add(store.beach) }
        }
        .onChange(of: phase) { old, p in
            if p == .active { shown = Date(); followNow = true; if !showSafety { Counts.visit() }; Task { await store.refresh(); await checkSurge() }; Task { await subscription.loadProducts() } }
            if old == .background, p != .background { openNearest() }   // opened again after being away
        }
        .onAppear { openNearest() }
        // "Now" keeps up with the clock while the app stays open (it read 10:09 at 10:12 in the beta check).
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                if followNow { shown = Date() }
            }
        }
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
        .onAppear { FloodMonitor.shared.onWarning = { show(.init(kind: .rising, text: $0)) } }
        .onChange(of: store.forecast?.generatedAt) { _, _ in Task { await checkSelectedBeach() } }
        .fullScreenCover(item: Binding(get: { webPage.map { WebPage(id: $0) } }, set: { webPage = $0?.id })) { p in
            if let f = store.forecast { WebPanel(beach: f.beach, forecast: f, page: p.id) { webPage = nil }.ignoresSafeArea() }
        }
        .fullScreenCover(isPresented: $seaSense) { SeaSenseView() }
        .sheet(item: $reading) { r in ReadingView(r: r).presentationDetents([.large]) }
        .sheet(isPresented: $timePicker) {
            if let f = store.forecast {
                TimePicker(f: f, start: shown, lastHour: lastHour(f)) { t in
                    if Access.canView(t, subscribed: subscription.isSubscribed) { shown = t; followNow = t <= Date() } else { paywall = true }
                }
                .presentationDetents([.medium])
            }
        }
        .sheet(item: $explain) { e in
            if let f = store.forecast { ExplainView(text: text(e, f), caveat: caveat(e, f)).presentationDetents([.medium]) }
        }
        .sheet(isPresented: $showSafety, onDismiss: { UserDefaults.standard.set(true, forKey: "seenSafety"); Counts.visit(); NearestBeach.shared.askPermission { key in Task { await store.select(key) } } }) {
            SafetyView(emergency: store.forecast?.emergencyLine ?? "In an emergency call 999 and ask for the Coastguard.",   // first version: Great Britain only
                       streamsLine: store.forecast.flatMap(SafetyView.streamsLine), store: store).presentationDetents([.medium, .large])
        }
        // ☰ > Settings and terms: the settings first, full height (it used to open the "Before you go" notice).
        .sheet(isPresented: $showSettings) {
            SafetyView(emergency: store.forecast?.emergencyLine ?? "In an emergency call 999 and ask for the Coastguard.",
                       streamsLine: store.forecast.flatMap(SafetyView.streamsLine), store: store, settings: true)
                .presentationDetents([.large])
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
        guard FloodPlaces.contains(lat: lat, lon: lon, in: tiles) else { return }
        // Once per rising tide (William, 28 Dec 2026), with the high water so people know when the danger passes.
        let high = f.tides.first { $0.type == .high && $0.t > Date() }?.t
        floodShownFor = f.beach
        // Kept per beach, apart from the alert where the phone is: looking at a beach at home mustn't silence the real alert later.
        let key = "floodShownHW-" + f.beach, h = (high ?? Date().addingTimeInterval(6 * 3600)).timeIntervalSince1970
        let saved = UserDefaults.standard.double(forKey: key)
        if saved > 0, abs(saved - h) < FloodWarning.sameTide { return }
        if await FloodMonitor.alreadyWarned(high) { return }   // the alert where the phone is covers a selected beach too
        if UserDefaults.standard.double(forKey: key) == h { return }
        UserDefaults.standard.set(h, forKey: key)
        show(.init(kind: .rising, text: FloodWarning.text(at: f.name, highWater: high.map { Units.clock($0, in: f.zone) })))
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
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $floodAlerts) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Flood Tide alerts").bold()
                    Text("Warns you in bays and by cliffs while the tide is rising, even with the app closed. Needs your location set to Always. To get the tide, an approximate position (about 1.5 by 2km) is sent to the Copernicus Marine Service.")
                        .font(.footnote)
                }
            }
            .tint(Theme.navy)
            .onChange(of: floodAlerts) { _, on in on ? FloodMonitor.shared.turnOn() : FloodMonitor.shared.turnOff(); checkFloodPermission() }
            // Below the switch, not in its label, so VoiceOver reaches the button on its own.
            if floodAlerts, let floodProblem {
                VStack(alignment: .leading, spacing: 6) {
                    Text(floodProblem).font(.footnote.bold()).foregroundStyle(Color(red: 0.725, green: 0.325, blue: 0.29))
                    Button("Open Settings") { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }
                        .font(.footnote.bold()).buttonStyle(.bordered).tint(Theme.navy)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onAppear { FloodMonitor.shared.onPermissionChange = { checkFloodPermission() }; checkFloodPermission() }
        .onChange(of: phase) { _, p in if p == .active { checkFloodPermission() } }   // back from Settings
    }

    private func checkFloodPermission() { Task { floodProblem = await FloodMonitor.shared.problem() } }

    // ☰ menu, top left as on the web: Data & safety, Sea Sense for schools, units, counts, terms.
    private var menuButton: some View {
        Button { showSafety = true } label: {
            Image(systemName: "line.3.horizontal").font(.title2.bold()).foregroundStyle(Theme.navy).padding(.vertical, 4)
        }
        .accessibilityLabel("Menu")
    }

    /// The last whole hour the forecast reaches, within the 5 days shown (web lastT).
    private func lastHour(_ f: Forecast) -> Date {
        let h0 = floor(Date().timeIntervalSince1970 / 3600) * 3600
        let end = min(h0 + Access.rangeDays * 86400, f.hours.last?.t.timeIntervalSince1970 ?? h0)
        return Date(timeIntervalSince1970: floor(end / 3600) * 3600)
    }

    /// The arrows: a day or an hour either way, kept between now and the end of the forecast (web go). Later times open
    /// the subscribe prompt for non-subscribers; the buttons always show.
    private func step(_ by: TimeInterval, _ f: Forecast) {
        let h0 = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / 3600) * 3600)
        let t = (followNow ? h0 : shown).addingTimeInterval(by)
        if t <= h0 { shown = Date(); followNow = true; return }
        let next = min(t, lastHour(f))
        if Access.canView(next, subscribed: subscription.isSubscribed) { shown = next; followNow = false } else { paywall = true }
    }

    // The four elements in their own colours, laid out like the eye-view scene: Streams strip at the top,
    // Wind and Swell in the middle, the flat compass strip, then the Tide strip along the bottom.
    private func elements(_ f: Forecast) -> some View {
        let h = f.conditions(at: shown)
        return VStack(spacing: 10) {
            if let s = f.stream(at: shown) {
                box(Theme.stream, Theme.navy, "Streams", explain: .streams,
                    "flowing \(f.streamDirection(s))" + (f.streamStage(at: shown).map { $0 == .slack ? " · slack water" : ", \($0.words)" } ?? "") + (f.streamStage(at: shown) == .slack ? "" : " · slack in \(Units.duration(s.slackAt.timeIntervalSince(shown)))"))   // never a speed (rulebook P15)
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

    // Just the numbers, "2-3ft" then "@6s": the official forecast height, then the largest (William, 28 Dec 2026); the explanation says what they mean.
    private func swellLines(_ h: HourlyConditions?) -> [String] {
        guard let size = h?.swellSize else { return ["–"] }
        return [size] + (h?.wavePeriodS.map { ["@" + Units.seconds($0)] } ?? [])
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
        guard let h = f.conditions(at: shown), let x = h.waveMaxM, let size = h.swellSize else { return "No wave forecast for this time." }
        var t = size.hasPrefix("<") ? "Even the largest waves you're likely to meet are only up to \(Units.waves(x))"
            : "The waves are around \(Units.typicalWaves(Units.usualWaveM(maxM: x, sigM: h.waveSigM))), and the largest you're likely to meet are up to \(Units.waves(x))"
        if let p = h.wavePeriodS { t += ". A wave arrives about every \(Int(p.rounded())) seconds (the period)" }
        t += ". The Swell badge shows this as \(swellLines(h).joined(separator: " "))" + (size.hasPrefix("<") ? "." : ": the height official forecasts give (the average of the biggest third of the waves), then the largest.")
        t += " Every so often a bigger wave than most comes through. Plan for the biggest, not the average."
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

struct WebPage: Identifiable { let id: String }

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
    @State private var manage = false
    var store: ForecastStore? = nil
    /// true = opened from ☰ > Settings and terms: settings first, no "Before you go" heading.
    var settings = false

    static func streamsLine(_ f: Forecast) -> String? {
        if f.streams == nil { return f.noStreams.map { "Tidal streams: \($0)" } }
        return f.streams?.note.map { "Accuracy: \($0)" }
    }

    var body: some View {
        // Scrolls (longer text on some beaches) and always opens at the top (web v=184).
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if settings { settingsBlock }
                Text(settings ? "Safety" : "Before you go").font(settings ? .headline : .title2.bold())
                Text("3D Beach Forecast shows forecast conditions. It never tells you to go or not to go. Check conditions on the beach and decide for yourself.")
                if let s = streamsLine { Text(s).font(.subheadline) }
                if let e = emergency { Text(e).bold() }   // by country (web app SOS)
                if !settings { settingsBlock }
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

    @ViewBuilder private var settingsBlock: some View {
        if settings { Text("Settings and terms").font(.title2.bold()) }
        HStack {
            Text("Units").bold(); Spacer()
            Picker("Units", selection: $units) {
                Text("Beach's country").tag("auto"); Text("Metric (m, °C)").tag("metric"); Text("Imperial (ft, °F)").tag("imperial")
            }
            .tint(Theme.navy)
            .onChange(of: units) { _, v in UserDefaults.standard.set(v, forKey: "tc-units"); ForecastStore.applyUnits(store?.forecast) }
        }
        // Sea Sense lives in the menu only (William, 26 Dec 2026: the navy bar at the top came out of the web app too).
        Button { seaSense = true } label: {
            HStack { Text("Sea Sense for schools").bold(); Spacer(); Image(systemName: "chevron.right") }
        }
        // Your Premium (UK subscription rules, contracts from Jan 2027): the plan's details to keep, Manage or cancel
        // Premium (Apple's own sheet) and Ask for a refund, in the app.
        Button { manage = true } label: {
            HStack { Text("Your Premium").bold(); Spacer(); Image(systemName: "chevron.right") }
        }
        .fullScreenCover(isPresented: $manage) { YourPremiumView() }
        Link("Terms of use", destination: Legal.terms).bold()
        Link("Privacy policy", destination: Legal.privacy).bold()
        Text("Visitor counts").font(.headline)
        Text(Counts.note)
        Text(Counts.noteMore).font(.subheadline)
        Toggle("Count my visits", isOn: $countOn).tint(Theme.navy).onChange(of: countOn) { _, v in Counts.on = v }
    }
}

/// Where the date and time row ends on the screen.
private struct RowBottom: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
