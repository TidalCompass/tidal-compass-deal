import SwiftUI
import WebKit

/// The 3D scene, drawn by the web app's own code bundled inside the app (William's choice via the coordinator, 24 Dec 2026):
/// it opens without a signal and always matches the web app, while everything around it stays native (guideline 4.2).
/// The bundle's Web/ folder is copied from the repo root at build time (project.yml "Copy web scene"). Only the scene is
/// shown: the rest of the page is hidden by `hideCSS`. The page fetches its own Met Office and Open-Meteo data, as on the web.
/// Taps on Streams, Wind, Swell and Tide come back to the app (`onLesson`) so they open the app's own pop-ups.
struct SceneWebView: UIViewRepresentable {
    let beach: String
    /// The time shown; nil = now.
    let shown: Date?
    var onLesson: (String) -> Void = { _ in }

    static let webRoot = Bundle.main.resourceURL!.appendingPathComponent("Web", isDirectory: true)

    /// Everything but the scene is hidden; the web app's own date row, share button, warnings and notices are the app's job.
    static let hideCSS = """
    body > *:not(#app) { display: none !important; }
    #app > *:not(#scene) { display: none !important; }
    #app { padding: 0 !important; margin: 0 !important; max-width: none !important; }
    #scene { border-radius: 0 !important; }
    #shareBtn, #soundBtn, #tubeBtn { display: none !important; }
    html, body { background: transparent !important; margin: 0 !important; overflow: hidden !important; }
    """

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let ucc = WKUserContentController()
        // Before the page's own scripts: which beach (the web app's per-beach pages do the same), and its entry file for
        // beaches kept in beaches/<key>.js. No nearest-beach jump, Rising Tide or Flood Tide checks inside the scene.
        var start = "window.TC_BEACH = \(Self.js(beach)); try { localStorage.setItem('tc-flood', '0'); localStorage.setItem('tc-surge', '0'); sessionStorage.setItem('tc-near', '1'); } catch (e) {}"
        if let entry = try? String(contentsOf: Self.webRoot.appendingPathComponent("beaches/\(beach).js"), encoding: .utf8) { start += "\n" + entry }
        ucc.addUserScript(WKUserScript(source: start, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let css = "const s = document.createElement('style'); s.textContent = \(Self.js(Self.hideCSS)); document.head.appendChild(s);"
        // Lesson taps: caught before the page's own handlers and sent to the app.
        let taps = """
        document.addEventListener('click', e => { const b = e.target.closest('[data-lesson]'); if (!b) return;
          e.stopImmediatePropagation(); e.preventDefault(); window.webkit.messageHandlers.tc.postMessage({ lesson: b.dataset.lesson }); }, true);
        """
        ucc.addUserScript(WKUserScript(source: css + "\n" + taps, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        ucc.add(context.coordinator, name: "tc")
        let cfg = WKWebViewConfiguration()
        cfg.userContentController = ucc
        cfg.allowsInlineMediaPlayback = true
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.isScrollEnabled = false
        web.navigationDelegate = context.coordinator
        web.loadFileURL(Self.webRoot.appendingPathComponent("index.html"), allowingReadAccessTo: Self.webRoot)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.parent = self   // another beach = a new view (ContentView gives it .id(beach))
        context.coordinator.setTime(web)
    }

    static func js(_ s: String) -> String {
        (try? String(data: JSONSerialization.data(withJSONObject: [s]), encoding: .utf8)).map { String($0.dropFirst().dropLast()) } ?? "\"\""
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var parent: SceneWebView
        var ready = false
        init(_ p: SceneWebView) { parent = p }

        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            if let d = m.body as? [String: Any], let k = d["lesson"] as? String { parent.onLesson(k) }
        }

        func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) { ready = true; setTime(web) }

        /// The page's own picker state: `sel` is the chosen hour (ms) or null for now; render() redraws.
        func setTime(_ web: WKWebView) {
            guard ready else { return }
            let t = parent.shown.map { String(Int64($0.timeIntervalSince1970 * 1000)) } ?? "null"
            web.evaluateJavaScript("try { sel = \(t); render(); } catch (e) {}")
        }

        // Links out of the scene (none expected) open in Safari, never inside the app.
        func webView(_ web: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let u = a.request.url, u.scheme == "https" || u.scheme == "http" { UIApplication.shared.open(u); decisionHandler(.cancel) }
            else { decisionHandler(.allow) }
        }
    }
}
