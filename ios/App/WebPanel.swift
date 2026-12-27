import SwiftUI
import WebKit
import ForecastKit

/// A page of the bundled web app shown on its own, full screen: the ☰ menu's About, Data & safety and Feedback, with the web's
/// own words, photo and forms (William, 27 Dec 2026: the app's menu must work like the web app's). Only the web's pop-up card is
/// shown; its Close and X come back to the app.
struct WebPanel: UIViewRepresentable {
    let beach: String
    let forecast: Forecast?
    /// The web menu item: "founder" (About), "datasafety" or "fbhub" (Feedback).
    let page: String
    let close: () -> Void

    static let css = """
    body > *:not(#sheet) { display: none !important; }
    #sheet, #sheet[hidden] { display: block !important; position: static !important; background: var(--ground) !important; }
    #sheet > .sheet-card { max-width: none !important; max-height: none !important; overflow: visible !important; border-radius: 0 !important;
      padding-top: calc(env(safe-area-inset-top) + 16px) !important; min-height: 100vh; }
    html, body { overflow-x: hidden !important; }
    """

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let ucc = WKUserContentController()
        // Before the page's scripts: the beach, its forecast, and no first-open notice, flood checks or nearest-beach jump.
        var start = "window.TC_BEACH = \(SceneWebView.js(beach)); try { localStorage.setItem('tc-disclaimer', '2'); \(Counts.on ? "localStorage.removeItem('tc-count');" : "localStorage.setItem('tc-count', 'off');") localStorage.setItem('tc-flood', '0'); localStorage.setItem('tc-surge', '0'); sessionStorage.setItem('tc-near', '1'); } catch (e) {}"
        if let entry = try? String(contentsOf: SceneWebView.webRoot.appendingPathComponent("beaches/\(beach).js"), encoding: .utf8) { start += "\n" + entry }
        if let j = SceneWebView.json(forecast) { start += "\nwindow.TC_FORECAST = \(j);" }
        ucc.addUserScript(WKUserScript(source: start, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let end = """
        const s = document.createElement('style'); s.textContent = \(SceneWebView.js(Self.css)); document.head.appendChild(s);
        document.getElementById('disclaimer').hidden = true;
        document.addEventListener('click', e => { if (e.target.closest('#sheetClose, #sheet .x-close')) { e.stopImmediatePropagation(); e.preventDefault(); window.webkit.messageHandlers.tc.postMessage({ close: true }); } }, true);
        // Data & safety's "Count my visits" switch is the app's own (Counts.on), not just the page's storage.
        document.addEventListener('change', e => { if (e.target.id === 'countOn') window.webkit.messageHandlers.tc.postMessage({ count: e.target.checked }); });
        try { window.tcApp.menu(\(SceneWebView.js(page))); } catch (e) { console.error(e); }
        window.scrollTo(0, 0);
        """
        ucc.addUserScript(WKUserScript(source: end, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        ucc.add(context.coordinator, name: "tc")
        let cfg = WKWebViewConfiguration()
        cfg.userContentController = ucc
        cfg.allowsInlineMediaPlayback = true
        cfg.setURLSchemeHandler(WebFiles(), forURLScheme: WebFiles.scheme)
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = UIColor(Theme.tideSchoolYellow)
        web.scrollView.backgroundColor = UIColor(Theme.tideSchoolYellow)
        web.navigationDelegate = context.coordinator
        web.load(URLRequest(url: URL(string: "\(WebFiles.scheme)://app/index.html")!))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) { context.coordinator.parent = self }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var parent: WebPanel
        init(_ p: WebPanel) { parent = p }
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let d = m.body as? [String: Any] else { return }
            if d["close"] != nil { parent.close() }
            if let on = d["count"] as? Bool { Counts.on = on }
        }
        // Web links and email links open outside the app.
        func webView(_ web: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let u = a.request.url, ["https", "http", "mailto"].contains(u.scheme ?? "") { UIApplication.shared.open(u); decisionHandler(.cancel) }
            else { decisionHandler(.allow) }
        }
    }
}

/// The ☰ menu as on the web app (style.css .menu): a white card under the button with About, Sea Sense for schools,
/// Data & safety and Feedback; the app adds Settings and terms (units, visit counts, terms of use, privacy policy).
struct MenuCard: View {
    let pick: (String) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            row("About", "founder")
            row("Sea Sense for schools", "schools")
            row("Data & safety", "datasafety")
            row("Feedback", "fbhub")
            row("Settings and terms", "settings")
        }
        .padding(6)
        .frame(minWidth: 240, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 14))
        .shadow(color: Theme.navy.opacity(0.25), radius: 14, y: 8)
        .fixedSize()
    }
    private func row(_ label: String, _ key: String) -> some View {
        Button { pick(key) } label: {
            Text(label).font(.system(size: 16)).foregroundStyle(Theme.navy)
                .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading).padding(.horizontal, 14).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
