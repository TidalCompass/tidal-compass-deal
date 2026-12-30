import SwiftUI
import WebKit
import ForecastKit

/// The 3D scene, drawn by the web app's own code bundled inside the app (William's choice via the coordinator, 24 Dec 2026):
/// it opens without a signal and always matches the web app, while everything around it stays native (guideline 4.2).
/// The bundle's Web/ folder is copied from the repo root at build time (project.yml "Copy web scene"). Only the scene is
/// shown: the rest of the page is hidden by `hideCSS`. The page is handed the app's own forecast (`forecast`, the data server's
/// file, as window.TC_FORECAST), so it fetches no weather or tide data itself (water quality overflow feeds still come from the page) and shows the same figures as the widget and
/// the native screens (27 Dec 2026: the scene's own Open-Meteo fetch gave 7-12kn while the widget said 6-10kn).
/// Taps on Streams, Wind, Swell and Tide come back to the app (`onLesson`) so they open the app's own pop-ups, and so does
/// a tap on the water quality test tube (`onWater`), which the page draws itself from the bundled water/ratings.json.
/// The page is served from the bundle as tcapp://app/ (WebFiles below) rather than file://, so its own fetches of bundled
/// files (ratings, coach and brand lists) work as they do on the web.
struct SceneWebView: UIViewRepresentable {
    let beach: String
    /// The time shown; nil = now.
    let shown: Date?
    /// The forecast the rest of the app shows; a newer one is passed in without reloading the page.
    var forecast: Forecast? = nil
    /// A pop-up the app wants from the page: the weather tapped in the native top, or the open one again for a new time.
    var ask = PageAsk()
    /// A pop-up the page couldn't draw, by its key: the app shows its own words instead.
    var onLesson: (String) -> Void = { _ in }
    /// The web app's own water quality pop-up, as words.
    var onRead: ((Reading) -> Void)? = nil
    /// The web app's own pop-up for that tap (tcApp.read), graphs and all, so it matches the web exactly.
    var onPages: ((InfoPages) -> Void)? = nil
    var onWater: () -> Void = {}
    /// The page's height whenever it changes (Risk Awareness grows and shrinks with the activity and the time shown).
    var onHeight: (CGFloat) -> Void = { _ in }

    static let webRoot = Bundle.main.resourceURL!.appendingPathComponent("Web", isDirectory: true)

    /// Everything but the scene is hidden; the web app's own date row, warnings and notices are the app's job. The share button
    /// stays (William, 28 Dec 2026): the page draws the picture and the app's own share sheet sends it.
    /// The map strip under the scene: 14pt gap + 140pt strip (style.css .map-strip).
    static let mapHeight: CGFloat = 154
    static let hideCSS = """
    body > *:not(#app) { display: none !important; }
    #app > *:not(#scene):not(.map-strip):not(.plan) { display: none !important; }
    #launch { display: none !important; }
    .map-strip { margin: 14px 0 0 !important; }
    #app { padding: 0 !important; margin: 0 !important; max-width: none !important; }
    #soundBtn { display: none !important; }
    html, body { background: transparent !important; margin: 0 !important; overflow: hidden !important; }
    """

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        context.coordinator.asked = ask.n
        let ucc = WKUserContentController()
        // Before the page's own scripts: which beach (the web app's per-beach pages do the same), and its entry file for
        // beaches kept in beaches/<key>.js. No nearest-beach jump, Rising Tide or Flood Tide checks inside the scene.
        var start = "window.TC_BEACH = \(Self.js(beach)); try { localStorage.setItem('tc-flood', '0'); localStorage.setItem('tc-surge', '0'); sessionStorage.setItem('tc-near', '1'); } catch (e) {}"
        if let entry = try? String(contentsOf: Self.webRoot.appendingPathComponent("beaches/\(beach).js"), encoding: .utf8) { start += "\n" + entry }
        if let j = Self.json(forecast) { start += "\nwindow.TC_FORECAST = \(j);"; context.coordinator.sent = forecast?.generatedAt }
        ucc.addUserScript(WKUserScript(source: start, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let css = "const s = document.createElement('style'); s.textContent = \(Self.js(Self.hideCSS)); document.head.appendChild(s);"
        // Lesson taps: caught before the page's own handlers and sent to the app.
        let taps = """
        document.addEventListener('click', e => {
          if (e.target.closest('#shareBtn')) { e.stopImmediatePropagation(); e.preventDefault(); Promise.resolve(window.tcApp && window.tcApp.share ? window.tcApp.share() : null).catch(() => null).then(r => window.webkit.messageHandlers.tc.postMessage({ share: r || false })); return; }
          if (e.target.closest('#tubeBtn')) { e.stopImmediatePropagation(); e.preventDefault(); Promise.resolve(window.tcApp && window.tcApp.water ? window.tcApp.water() : null).catch(() => null).then(r => window.webkit.messageHandlers.tc.postMessage({ water: true, read: r })); return; }
          const b = e.target.closest('[data-lesson]'); if (!b) return;
          e.stopImmediatePropagation(); e.preventDefault(); let r = null; try { r = window.tcApp && window.tcApp.read(b.dataset.lesson); } catch (x) { console.error(x); }
          window.webkit.messageHandlers.tc.postMessage({ lesson: b.dataset.lesson, read: r }); }, true);
        """
        // The page tells the app how tall it is, so the web view grows with Risk Awareness and nothing scrolls inside it.
        let size = "new ResizeObserver(() => window.webkit.messageHandlers.tc.postMessage({ height: Math.ceil(document.getElementById('app').getBoundingClientRect().height) })).observe(document.getElementById('app'));"
        ucc.addUserScript(WKUserScript(source: css + "\n" + taps + "\n" + size, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        ucc.add(context.coordinator, name: "tc")
        let cfg = WKWebViewConfiguration()
        cfg.userContentController = ucc
        cfg.allowsInlineMediaPlayback = true
        cfg.setURLSchemeHandler(WebFiles(), forURLScheme: WebFiles.scheme)
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.isScrollEnabled = false
        web.navigationDelegate = context.coordinator
        web.load(URLRequest(url: URL(string: "\(WebFiles.scheme)://app/index.html")!))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.parent = self   // another beach = a new view (ContentView gives it .id(beach))
        context.coordinator.setTime(web)
        // A newer forecast from the app (the 3-hourly server run): hand it over and redraw.
        context.coordinator.setForecast(web)
        context.coordinator.answer(web)
    }

    static func json(_ f: Forecast?) -> String? { (try? f?.encoded()).flatMap { String(data: $0, encoding: .utf8) } }

    static func js(_ s: String) -> String {
        (try? String(data: JSONSerialization.data(withJSONObject: [s]), encoding: .utf8)).map { String($0.dropFirst().dropLast()) } ?? "\"\""
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var parent: SceneWebView
        var ready = false
        var sent: Date?
        var asked = 0
        init(_ p: SceneWebView) { parent = p }

        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let d = m.body as? [String: Any] else { return }
            if let h = d["height"] as? Double, h > 0 { parent.onHeight(CGFloat(h)); return }
            if let k = d["lesson"] as? String {
                if let r = d["read"] as? [String: Any], let onPages = parent.onPages, let p = InfoPages(web: r) { onPages(p) } else { parent.onLesson(k) }
            }
            if d["share"] != nil {
                guard let r = d["share"] as? [String: Any], let s = r["img"] as? String, let comma = s.firstIndex(of: ","),
                      let data = Data(base64Encoded: String(s[s.index(after: comma)...])), let image = UIImage(data: data) else {
                    Self.present(alert: "Sorry, the picture couldn't be made. Please try again.")
                    return
                }
                Self.present(items: [image, (r["text"] as? String) ?? ""])
                return
            }
            if d["water"] != nil {
                if let r = d["read"] as? [String: Any], let onRead = parent.onRead, let read = Reading(web: r) { onRead(read) } else { parent.onWater() }
            }
        }

        func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) { ready = true; setForecast(web); setTime(web) }

        /// The iPhone's share sheet, from whatever screen is on top.
        static func present(items: [Any]) {
            guard let top = topController() else { return }
            let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = top.view
            top.present(sheet, animated: true)
        }

        static func present(alert text: String) {
            guard let top = topController() else { return }
            let a = UIAlertController(title: nil, message: text, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "OK", style: .default))
            top.present(a, animated: true)
        }

        private static func topController() -> UIViewController? {
            guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }),
                  var top = scene.keyWindow?.rootViewController else { return nil }
            while let next = top.presentedViewController { top = next }
            return top
        }

        /// Waits for the page: one that arrives while it loads is handed over when it has finished.
        func setForecast(_ web: WKWebView) {
            guard ready, let f = parent.forecast, f.generatedAt != sent, let j = SceneWebView.json(f) else { return }
            sent = f.generatedAt
            web.evaluateJavaScript("try { window.tcApp.forecast(\(j)); } catch (e) { console.error(e); }")
        }

        /// The page's own picker state: the chosen hour (ms) or null for now (window.tcApp in app.js, which redraws).
        func setTime(_ web: WKWebView) {
            guard ready else { return }
            let t = parent.shown.map { String(Int64($0.timeIntervalSince1970 * 1000)) } ?? "null"
            web.evaluateJavaScript("try { window.tcApp.time(\(t)); } catch (e) { console.error(e); }")
        }

        /// The page's own pop-up with its graphs and blocks, for the time shown (setTime has already run); the app's own words
        /// if the page isn't ready or can't draw it.
        func answer(_ web: WKWebView) {
            let ask = parent.ask
            guard ask.n != asked else { return }
            asked = ask.n
            guard ready else { DispatchQueue.main.async { self.parent.onLesson(ask.key) }; return }   // not while SwiftUI is updating the view
            web.evaluateJavaScript("(() => { try { return window.tcApp.read(\(SceneWebView.js(ask.key))); } catch (e) { console.error(e); return null; } })()") { [weak self] r, _ in
                guard let self else { return }
                if let d = r as? [String: Any], let onPages = self.parent.onPages, let p = InfoPages(web: d) { onPages(p) } else { self.parent.onLesson(ask.key) }
            }
        }

        // Links out of the scene (none expected) open in Safari, never inside the app.
        func webView(_ web: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let u = a.request.url, u.scheme == "https" || u.scheme == "http" { UIApplication.shared.open(u); decisionHandler(.cancel) }
            else { decisionHandler(.allow) }
        }
    }
}

/// Which of the page's pop-ups to hand over; a new number each time asks again.
struct PageAsk: Equatable {
    var key = "weather"
    var n = 0
}

/// Serves the bundled Web/ folder to the scene as tcapp://app/<path> (query strings ignored), so the page's fetch() of its own
/// files works; anything outside Web/ is refused.
final class WebFiles: NSObject, WKURLSchemeHandler {
    static let scheme = "tcapp"
    private static let types = ["html": "text/html", "js": "text/javascript", "css": "text/css", "json": "application/json", "png": "image/png",
                                "jpg": "image/jpeg", "svg": "image/svg+xml", "mp4": "video/mp4", "webmanifest": "application/manifest+json"]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        let root = SceneWebView.webRoot.standardizedFileURL
        let file = root.appendingPathComponent(url.path.isEmpty || url.path == "/" ? "index.html" : String(url.path.dropFirst())).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file) else {
            task.didReceive(HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: [:])!)
            task.didReceive(Data()); task.didFinish(); return
        }
        let type = Self.types[file.pathExtension.lowercased()] ?? "application/octet-stream"
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                        headerFields: ["Content-Type": type, "Content-Length": String(data.count), "Cache-Control": "no-cache"])!)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
