import Foundation

/// Private totals, the same as the web app (William, 24 Dec 2026). Each count is one line on a Google Form, holding only what
/// was opened: no id is made or sent, and nothing links one count to another. Totals go to William's private Google Sheets
/// ("App visits", "Kit Store taps"). A count that can't be sent is dropped, never shown as an error.
/// Who is left out: test builds, and anyone who switched "Count my visits" off (Data & safety, first-open notice).
/// UK (PECR as changed by the Data (Use and Access) Act 2025): keeping something on the phone for statistics needs clear
/// information and an easy no, so the visit count only starts once the first-open notice explaining it is closed. Outside the
/// UK nothing is kept and a visit counts as "Not known".
enum Counts {
    private static let tally = (form: "1FAIpQLSdorxDB33BT-JzHFMAmzMtphjw0_lmwtaSmo1-peNiHO3a2fA", kind: "entry.1867798972", which: "entry.323388151")
    private static let kit = (form: "1FAIpQLSd0X_yyneHycUN-eXuJftfrQ4ZY7MkqXjqkOaNbznlRY4onPw", brand: "entry.57245186", what: "entry.369209308", tab: "entry.1525966688")

    /// Same words as the web app's Data & safety page.
    static let note = "To help us improve the app, it counts how many people open it each day, how many come back, and which beaches, pages and Kit Store brands they open. It doesn't record who you are. Brands may be shown their own totals."
    static let noteMore = "In the UK, your phone remembers the last day you opened the app and whether you'd been before, so returning visits can be counted. That stays on your phone. Outside the UK, nothing is kept on your phone for this. The counts go through Google Forms into our private Google Sheet."

    static var on: Bool {
        get { UserDefaults.standard.string(forKey: "tc-count") != "off" }
        set {
            if newValue { UserDefaults.standard.removeObject(forKey: "tc-count") }
            else { UserDefaults.standard.set("off", forKey: "tc-count"); UserDefaults.standard.removeObject(forKey: "tc-visit") }
        }
    }

    private static var canCount: Bool {
        #if DEBUG || targetEnvironment(simulator)
        return false   // only App Store and TestFlight builds count, never Xcode runs (William's own testing)
        #else
        return on
        #endif
    }
    private static let uk = TimeZone.current.identifier == "Europe/London"
    private static var sent = Set<String>()   // once per opening of the app
    private static var visitDay: String?

    private static func send(_ form: String, _ fields: [String: String]) {
        guard let url = URL(string: "https://docs.google.com/forms/d/e/\(form)/formResponse") else { return }
        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.httpShouldHandleCookies = false
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var c = URLComponents(); c.queryItems = fields.map { URLQueryItem(name: $0.key, value: $0.value) }
        r.httpBody = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        URLSession(configuration: .ephemeral).dataTask(with: r).resume()
    }

    /// "Beach" (after 5 seconds on screen) or "Page" (Coach Finder, Kit Store, Sea Sense).
    static func count(_ kind: String, _ which: String) {
        guard canCount, sent.insert(kind + which).inserted else { return }
        send(tally.form, [tally.kind: kind, tally.which: which])
    }

    /// A brand's profile opened, or its Shop button tapped. Once per brand per opening of the app.
    static func kitTap(brand: String, what: String, tab: String) {
        guard canCount, sent.insert("kit" + what + brand).inserted else { return }
        send(kit.form, [kit.brand: brand, kit.what: what, kit.tab: tab])
    }

    /// One visit per phone per day: New, First return, Regular (UK) or Not known (elsewhere).
    static func visit() {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_GB")
        let today = f.string(from: Date())
        guard canCount, visitDay != today else { return }
        visitDay = today
        var which = "Not known"
        if uk {
            let parts = (UserDefaults.standard.string(forKey: "tc-visit") ?? "").split(separator: " ").map(String.init)
            let day = parts.first, n = parts.count > 1 ? parts[1] : nil
            if day == today { return }
            which = day == nil ? "New" : n == "1" ? "First return" : "Regular"
            UserDefaults.standard.set("\(today) \(day == nil ? 1 : 2)", forKey: "tc-visit")
        }
        send(tally.form, [tally.kind: "Visit", tally.which: which])
    }
}
