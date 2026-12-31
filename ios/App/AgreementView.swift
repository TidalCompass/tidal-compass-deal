import SwiftUI

/// Terms of use and privacy policy (needed in the version sent to Apple around 9 Feb 2027; the US and Canada launch makes
/// agreed terms part of the insurance cover). Shown once before the first-open safety notice, and again whenever
/// `Legal.version` goes up because the terms changed. The words here and both documents are DRAFT PLACEHOLDERS: the final
/// wording comes from the "Arrange US and Canada insurance cover" thread's guide, agreed by William and a solicitor.
/// Age checks for US states that require them would sit here too (Apple's Declared Age Range), once the solicitor says which.
enum Legal {
    /// 2 = the paid launch terms (legal pages thread, 30 Dec 2026): everyone agrees again.
    static let version = 2
    /// Placeholder addresses until the documents are published (they must be live before App Review).
    static let terms = URL(string: "https://tidalcompass.github.io/tidal-compass-deal/terms.html")!
    static let privacy = URL(string: "https://tidalcompass.github.io/tidal-compass-deal/privacy.html")!
    static var agreed: Bool { UserDefaults.standard.integer(forKey: "tc-terms") >= version }
    /// Proof of agreement, kept on the phone only for now (no server record until the solicitor decides, insurance thread
    /// 24 Dec 2026): the terms version, date and time, and the app version. Keep a dated copy of every version of the screen.
    static func agree() {
        UserDefaults.standard.set(version, forKey: "tc-terms")
        UserDefaults.standard.set(["version": version, "at": ISO8601DateFormatter().string(from: Date()),
                                   "app": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""], forKey: "tc-terms-record")
    }
}

struct AgreementView: View {
    /// The country's emergency words from the forecast ("call 999 and ask for the Coastguard").
    var emergency = "call 999 and ask for the Coastguard"
    let onAgree: () -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Draft from the insurance thread's guide ("Draft agreement screen for the iPhone app", 24 Dec 2026), for the
                // solicitor to correct. No X on this one screen (a clear act of agreement): William's call, as his rule is an X on every pop-up.
                Text("Before you start").font(.title2.bold())
                Text("**3D Beach Forecast is a guide, not a guarantee.** Forecasts and warnings can be wrong, late or missing. They don't see local effects such as piers, groynes or rip currents.")
                Text("**No warning doesn't mean it's safe.** The sea can be dangerous in any conditions.")
                Text("**You make your own decisions.** Always look at the sea yourself, and check local signs, flags and official warnings. You are responsible for your own safety and for anyone in your care.")
                Text("The app describes conditions. It never recommends doing something or not doing it, and it isn't for navigation.")
                Text("In an emergency, \(emergency).")
                Text("By tapping **I agree**, you agree to the [Terms of use](\(Legal.terms.absoluteString)). The [Privacy policy](\(Legal.privacy.absoluteString)) explains how we use your information. If you're under 18, ask a parent or guardian to read this and agree for you.")
            }
            .padding().padding(.top, 40)
        }
        // Always in view at the bottom: on an iPhone SE it sat just below the screen, so the text could look finished
        // with no way on (size check, 27 Dec 2026).
        .safeAreaInset(edge: .bottom) {
            Button { Legal.agree(); onAgree() } label: {
                Text("I agree").bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
            }
            .padding(.horizontal).padding(.vertical, 10)
            .background(Theme.tideSchoolYellow)
        }
        .tint(Theme.navy).foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .interactiveDismissDisabled()
    }
}
