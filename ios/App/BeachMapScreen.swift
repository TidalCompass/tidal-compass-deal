import SwiftUI
import WebKit
import ForecastKit

/// Where the map of beaches starts: every beach, one country, or one region of it.
struct MapPlace: Identifiable {
    var country: String?
    var region: String?
    var id: String { "\(country ?? "")/\(region ?? "")" }
}

/// "Map of beaches" (William, 31 Dec 2026): a dot for every beach with a forecast, for planning a trip. It is the web app's own map
/// (app.js beachMap), drawn from the outline bundled in Web/beaches/map.js: no map service and no signal needed, and nothing
/// about where someone looks leaves the phone. Only beaches in countries that are switched on are shown (NearestBeach.list).
struct BeachMapScreen: View {
    @Environment(\.dismiss) private var dismiss
    let current: String
    let place: MapPlace
    let pick: (String) -> Void

    var body: some View {
        NavigationStack {
            BeachMapWeb(current: current, place: place, pick: pick)
                .background(Theme.tideSchoolYellow.ignoresSafeArea())
                .navigationTitle("Map of beaches")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Theme.tideSchoolYellow, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 16, weight: .bold)) }
                            .foregroundStyle(Theme.navy).accessibilityLabel("Close")
                    }
                }
        }
        .tint(Theme.navy)
    }
}

private struct BeachMapWeb: UIViewRepresentable {
    let current: String
    let place: MapPlace
    let pick: (String) -> Void

    /// Only the map, its buttons and its line of help: the title and X are the app's own.
    static let css = """
    body > *:not(#finder) { display: none !important; }
    #finder { position: fixed !important; inset: 0 !important; background: var(--ground) !important; }
    #finder > .sheet-card { max-width: none !important; height: 100% !important; max-height: none !important; min-height: 0 !important; border-radius: 0 !important; padding: 8px 16px 12px !important; }
    #finder .x-close, #finder .finder-head, #finder .search { display: none !important; }
    html, body { overflow: hidden !important; }
    """

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let ucc = WKUserContentController()
        // Before the page's scripts, as in WebPanel, plus the app's own favourites so the stars match.
        var start = "window.TC_BEACH = \(SceneWebView.js(current)); try { localStorage.setItem('tc-disclaimer', '2'); localStorage.setItem('tc-count', 'off'); localStorage.setItem('tc-flood', '0'); localStorage.setItem('tc-surge', '0'); sessionStorage.setItem('tc-near', '1'); localStorage.setItem('tc-fav', JSON.stringify(\(Self.list(Favourites.all)))); } catch (e) {}"
        if let entry = try? String(contentsOf: SceneWebView.webRoot.appendingPathComponent("beaches/\(current).js"), encoding: .utf8) { start += "\n" + entry }
        ucc.addUserScript(WKUserScript(source: start, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        var at = "null"
        if let c = place.country { at = "{ country: \(SceneWebView.js(c)), region: \(place.region.map { SceneWebView.js($0) } ?? "null") }" }
        let end = """
        const s = document.createElement('style'); s.textContent = \(SceneWebView.js(Self.css)); document.head.appendChild(s);
        document.getElementById('disclaimer').hidden = true;
        try { window.tcApp.map(\(Self.list(NearestBeach.list.map(\.key))), \(at)); } catch (e) { console.error(e); }
        """
        ucc.addUserScript(WKUserScript(source: end, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        ucc.add(context.coordinator, name: "tc")
        let cfg = WKWebViewConfiguration()
        cfg.userContentController = ucc
        cfg.setURLSchemeHandler(WebFiles(), forURLScheme: WebFiles.scheme)
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = UIColor(Theme.tideSchoolYellow)
        web.scrollView.backgroundColor = UIColor(Theme.tideSchoolYellow)
        web.scrollView.isScrollEnabled = false   // the map itself is dragged and zoomed, never the page
        web.load(URLRequest(url: URL(string: "\(WebFiles.scheme)://app/index.html")!))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) { context.coordinator.parent = self }

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "tc")
    }

    private static func list(_ keys: [String]) -> String { "[" + keys.map { SceneWebView.js($0) }.joined(separator: ",") + "]" }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var parent: BeachMapWeb
        init(_ p: BeachMapWeb) { parent = p }
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let d = m.body as? [String: Any] else { return }
            if let k = d["fav"] as? String { Favourites.toggle(k) }
            if let k = d["beach"] as? String { parent.pick(k) }
        }
    }
}
