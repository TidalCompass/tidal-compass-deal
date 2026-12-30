import SwiftUI
import WebKit

/// The Tide, Streams, Wind, Swell, rip and race pop-ups as the web app draws them (tcApp.read in app.js), so their graphs and
/// blocks match the web exactly (William, 30 Dec 2026). `pages` holds the pop-up and the ones its buttons open: "intensity"
/// (Tidal Intensity) and "lesson" (Learn more).
struct InfoPages: Identifiable {
    let id = UUID()
    let first: String
    let pages: [String: String]

    init?(web d: [String: Any]) {
        guard let first = d["first"] as? String, let pages = d["pages"] as? [String: String], pages[first] != nil else { return nil }
        self.first = first; self.pages = pages
    }
}

/// Shows the pages in the app's own sheet. The words and drawings are already made, so nothing is loaded or worked out here.
struct InfoPagesView: UIViewRepresentable {
    let pages: InfoPages

    static let css = """
    body { padding: 0; } #card { padding: 20px; } #card h2 { margin: 0 0 6px; padding-right: 50px; font-size: 22px; }
    """

    private var html: String {
        let style = (try? String(contentsOf: SceneWebView.webRoot.appendingPathComponent("style.css"), encoding: .utf8)) ?? ""
        let data = (try? JSONSerialization.data(withJSONObject: pages.pages)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"   // escapes every "/", so no page can end the script early
        return """
        <!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
        <style>\(style)</style><style>\(Self.css)</style></head><body><div class="sheet-card" id="card"></div><script>
        const pages = \(data), card = document.getElementById('card'), show = k => { if (!pages[k]) return; card.innerHTML = pages[k]; window.scrollTo(0, 0); };
        document.addEventListener('click', e => { const b = e.target.closest('[data-more], #learnMore'); if (b) show(b.id === 'learnMore' ? 'lesson' : b.dataset.more); });
        show(\(SceneWebView.js(pages.first)));
        </script></body></html>
        """
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let web = WKWebView(frame: .zero)
        web.isOpaque = false
        web.backgroundColor = UIColor(Theme.tideSchoolYellow)
        web.scrollView.backgroundColor = UIColor(Theme.tideSchoolYellow)
        web.navigationDelegate = context.coordinator
        web.loadHTMLString(html, baseURL: nil)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        // Links (the race guidance's sources) open in Safari, never inside the app.
        func webView(_ web: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let u = a.request.url, u.scheme == "https" || u.scheme == "http" { UIApplication.shared.open(u); decisionHandler(.cancel) }
            else { decisionHandler(.allow) }
        }
    }
}
