import SwiftUI
import UIKit
import ForecastKit

/// One slim navy banner with light blue text across the top of the app, for every user (William, 30 Dec 2026: "let's include
/// the banner for all app users, so only the text needs to change"). Design approved 30 Dec (project file sponsor-mockup/).
/// What it says and what a tap opens depend on the person:
///   - joined through a sponsor's offer code: "Proudly sponsored by X", tap opens the sponsor's page
///   - on the free plan: "Planning ahead? Upgrade to Premium", tap opens the Premium screen. Shown in the beta too (William,
///     30 Dec 2026); while everything is free, that screen says so and has no buy buttons.
///   - paying, no sponsor: "Share with a friend", tap opens the iPhone's share sheet with the app's link (William, 30 Dec 2026).
///     A reward for friends who subscribe comes later; don't mention it here until it's built.
/// Never promise safety in any of these lines.
enum BannerText {
    /// The free-plan line: plain part, then the bold part. William's own words (30 Dec 2026, 11:15). The paid plan is "Premium".
    static let free = ("Planning ahead?", "Upgrade to Premium")
    /// What a paying person without a sponsor sees (plain part, bold part).
    static let paid = ("Enjoying the app?", "Share with a friend")
    /// The link the share sheet sends. Switch to the App Store page (apps.apple.com/app/id<number>) once the app is out.
    static let shareLink = URL(string: "https://tidalcompass.github.io/tidal-compass-deal/")!
    static let shareMessage = "3D Beach Forecast: tides, tidal streams, swell and wind at your beach in one picture."
}

/// A business that pays for families' subscriptions. Each has its own Apple offer code, so the app knows the sponsor from
/// the subscription itself, even on a new phone (Apple allows 10 active offers per subscription).
struct Sponsor: Identifiable {
    let id: String            // the Apple offer ID
    let name: String
    let logo: String?         // address on the sponsor's own site, used only with their OK
    let thanks: String
    let about: String
    let why: String?          // only their own words
    let pays: String?
    let website: String

    /// Only sponsors who have approved their page go here. Wales & West Housing waits for its OK (30 Dec 2026).
    static let all: [Sponsor] = []
    static func forOffer(_ id: String?) -> Sponsor? { id.flatMap { o in all.first { $0.id == o } } }
}

struct TopBanner: View {
    @Environment(SubscriptionStore.self) private var subscription
    @State private var paywall = false
    @State private var sponsorPage: Sponsor?

    private var content: (String, String, () -> Void)? {
        if let s = Sponsor.forOffer(subscription.offerID) { return ("Proudly sponsored by", s.name, { sponsorPage = s }) }
        if subscription.isSubscribed { return (BannerText.paid.0, BannerText.paid.1, share) }
        return (BannerText.free.0, BannerText.free.1, { paywall = true })
    }

    private func share() {
        let sheet = UIActivityViewController(activityItems: [BannerText.shareMessage, BannerText.shareLink], applicationActivities: nil)
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        sheet.popoverPresentationController?.sourceView = top?.view
        top?.present(sheet, animated: true)
    }

    var body: some View {
        if let (plain, bold, tap) = content {
            Button(action: tap) {
                HStack(spacing: 10) {
                    // Tide School lifering, top left (William, 30 Dec 2026): the app icon's ring with the middle words taken out.
                    Image("Lifering").resizable().scaledToFit().frame(width: 30, height: 30).accessibilityHidden(true)
                    (Text(plain + " ") + Text(bold).bold()).lineLimit(1).minimumScaleFactor(0.85)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold))
                }
                .font(.subheadline).foregroundStyle(Theme.stream)
                .padding(.leading, 10).padding(.trailing, 16).padding(.vertical, 6).frame(minHeight: 44)
                .frame(maxWidth: .infinity).background(Theme.swell.ignoresSafeArea(edges: .top))   // red warning screens cover it (full screen)
            }
            .accessibilityLabel(plain + " " + bold)
            .sheet(isPresented: $paywall) { PaywallView() }
            .sheet(item: $sponsorPage) { SponsorPage(sponsor: $0) }
        }
    }
}

/// The white thank-you page a sponsor's banner opens (approved design, 30 Dec 2026).
struct SponsorPage: View {
    @Environment(\.dismiss) private var dismiss
    let sponsor: Sponsor
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let l = sponsor.logo { WebPicture(url: l, fill: false).frame(height: 70) }
                Text(sponsor.thanks).font(.title.bold())
                Text("About \(sponsor.name)").font(.headline); Text(sponsor.about)
                if let w = sponsor.why { Text("Why they sponsor").font(.headline); Text(w) }
                if let p = sponsor.pays { Text("What it pays for").font(.headline); Text(p) }
                if let u = URL(string: sponsor.website) {
                    Link(destination: u) {
                        Label("Visit \(sponsor.name)", systemImage: "arrow.up.right").bold().frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Theme.tideSchoolYellow, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(Theme.navy)
                    }
                }
            }
            .padding(20).padding(.top, 30)
        }
        .foregroundStyle(Theme.navy).background(Color.white.ignoresSafeArea()).closeBox { dismiss() }
    }
}
