import SwiftUI
import WebKit

/// The Weather, Tide, Streams, Wind, Swell, rip and race pop-ups as the web app draws them (tcApp.read in app.js), so their graphs and
/// blocks match the web exactly (William, 30 Dec 2026). `pages` holds the pop-up and the ones its buttons open: "intensity"
/// (Tidal Intensity), "lesson" (Learn more), or from the weather "water", "vis", "uv" and "pressure".
struct InfoPages: Identifiable {
    let id = UUID()
    let first: String
    let pages: [String: String]

    init?(web d: [String: Any]) {
        guard let first = d["first"] as? String, let pages = d["pages"] as? [String: String], pages[first] != nil else { return nil }
        self.first = first; self.pages = pages
    }
}

/// The app's own box around the pages, just under the date and time row, which stays in use (William, 30 Dec 2026): X goes back one box at a time, then closes (William, 30 Dec 2026).
struct InfoPagesView: View {
    let pages: InfoPages
    let close: () -> Void
    @State private var page: String

    init(pages: InfoPages, close: @escaping () -> Void) {
        self.pages = pages; self.close = close
        _page = State(initialValue: pages.first)
    }

    /// The Weather box is sky blue, as on the web, so its clouds and sun stand out (William, 1 Jan 2027). Same blue as style.css.
    private var fill: Color { InfoPagesWeb.isSky(pages, page) ? InfoPagesWeb.sky : Theme.tideSchoolYellow }

    var body: some View {
        InfoPagesWeb(pages: pages, page: $page)
            .background(fill.ignoresSafeArea())
            .closeBox(fill: fill) { if page == pages.first { close() } else { page = pages.first } }
    }
}

/// Shows one of the pages. The words and drawings are already made, so nothing is loaded or worked out here.
struct InfoPagesWeb: UIViewRepresentable {
    let pages: InfoPages
    @Binding var page: String

    static let css = """
    body { padding: 0; } #card { padding: 20px; max-height: none; overflow: visible; border-radius: 0; } #card h2 { margin: 0 0 6px; padding-right: 50px; font-size: 22px; }
    html:has(.wx-now), html:has(.wx-now) body { background: #62B8EE; }
    """
    static let sky = Color(red: 98 / 255, green: 184 / 255, blue: 238 / 255)
    static func isSky(_ p: InfoPages, _ page: String) -> Bool { p.pages[page]?.contains("wx-now") ?? false }

    /// Escapes every "/", so no page can end the script early.
    static func json(_ p: [String: String]) -> String { (try? JSONSerialization.data(withJSONObject: p)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}" }

    private var html: String {
        let style = (try? String(contentsOf: SceneWebView.webRoot.appendingPathComponent("style.css"), encoding: .utf8)) ?? ""
        let data = Self.json(pages.pages)
        return """
        <!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
        <style>\(style)</style><style>\(Self.css)</style></head><body><div class="sheet-card" id="card"></div><script>
        let pages = \(data); const first = \(SceneWebView.js(pages.first)), card = document.getElementById('card');
        let at = 0, on = first;   // going back returns to where you left the first box
        const show = k => { if (!pages[k]) return; if (on === first) at = window.scrollY; card.innerHTML = pages[k]; on = k; window.scrollTo(0, k === first ? at : 0); };
        document.addEventListener('click', e => { const b = e.target.closest('[data-more], #learnMore'); if (!b) return; const k = b.id === 'learnMore' ? 'lesson' : b.dataset.more;
          show(k); if (window.webkit?.messageHandlers?.tc) window.webkit.messageHandlers.tc.postMessage(k); });
        const fresh = p => { pages = p; const y = window.scrollY; if (!pages[on]) on = first; card.innerHTML = pages[on]; window.scrollTo(0, y); };   // another time, the same page and place
        show(first);
        </script></body></html>
        """
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(context.coordinator, name: "tc")
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        paint(web)
        web.navigationDelegate = context.coordinator
        web.loadHTMLString(html, baseURL: nil)
        return web
    }

    /// Behind the page, where it bounces past its ends.
    private func paint(_ web: WKWebView) {
        let c = UIColor(Self.isSky(pages, page) ? Self.sky : Theme.tideSchoolYellow)
        web.backgroundColor = c; web.scrollView.backgroundColor = c
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        paint(web)
        context.coordinator.parent = self
        if context.coordinator.shown != pages.id {   // the same box for another time: new pages, same place
            context.coordinator.shown = pages.id
            web.evaluateJavaScript("fresh(\(Self.json(pages.pages)))")
        }
        guard context.coordinator.on != page else { return }   // X in the app's sheet: the page follows
        context.coordinator.on = page
        web.evaluateJavaScript("show(\(SceneWebView.js(page)))")
    }

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "tc")   // it holds on to the coordinator otherwise
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var parent: InfoPagesWeb
        var on: String
        var shown: UUID
        init(_ p: InfoPagesWeb) { parent = p; on = p.pages.first; shown = p.pages.id }

        /// A button in the page opened another one.
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let k = m.body as? String, parent.pages.pages[k] != nil else { return }
            on = k; parent.page = k
        }

        // Links (the race guidance's sources) open in Safari, never inside the app.
        func webView(_ web: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let u = a.request.url, u.scheme == "https" || u.scheme == "http" { UIApplication.shared.open(u); decisionHandler(.cancel) }
            else { decisionHandler(.allow) }
        }
    }
}
