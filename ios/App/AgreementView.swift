import SwiftUI

/// Terms of use and privacy policy (needed in the version sent to Apple around 9 Feb 2027; the US and Canada launch makes
/// agreed terms part of the insurance cover). Shown once before the first-open safety notice, and again whenever
/// `Legal.version` goes up because the terms changed. The words here and both documents are DRAFT PLACEHOLDERS: the final
/// wording comes from the "Arrange US and Canada insurance cover" thread's guide, agreed by William and a solicitor.
/// Age checks for US states that require them would sit here too (Apple's Declared Age Range), once the solicitor says which.
enum Legal {
    static let version = 1
    /// Placeholder addresses until the documents are published (they must be live before App Review).
    static let terms = URL(string: "https://tidalcompass.github.io/tidal-compass-deal/terms.html")!
    static let privacy = URL(string: "https://tidalcompass.github.io/tidal-compass-deal/privacy.html")!
    static var agreed: Bool { UserDefaults.standard.integer(forKey: "tc-terms") >= version }
    static func agree() { UserDefaults.standard.set(version, forKey: "tc-terms") }
}

struct AgreementView: View {
    let onAgree: () -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Before you start").font(.title2.bold())
                Text("3D Beach Forecast shows forecast conditions to help you plan. It never tells you to go or not to go: you decide for yourself, and you're responsible for your own safety.")
                Text("Please read and agree to our terms of use. Our privacy policy explains what the app keeps and sends.")
                Link("Terms of use", destination: Legal.terms).bold()
                Link("Privacy policy", destination: Legal.privacy).bold()
                Button { Legal.agree(); onAgree() } label: {
                    Text("I agree").bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                }
            }
            .padding().padding(.top, 40)
        }
        .tint(Theme.navy).foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .interactiveDismissDisabled()
    }
}
