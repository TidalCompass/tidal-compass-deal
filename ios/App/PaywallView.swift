import SwiftUI
import StoreKit
import ForecastKit

/// Premium (William's name for the paid plan, 30 Dec 2026), opened when someone on the free plan taps ‹ ›, any time ahead,
/// or the "Upgrade to Premium" banner. Apple requires: price and period, auto-renew note, Terms and Privacy links, Restore.
struct PaywallView: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var busy = false
    @State private var manage = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Premium").padding(.top, 40).font(.largeTitle.bold())
                Text("Live conditions are free. Premium adds the next 5 days:")
                VStack(alignment: .leading, spacing: 8) {
                    Label("Step through every hour of the next 5 days", systemImage: "clock")
                    Label("Tides, tidal streams, wind and swell in the 3D view for any of those hours", systemImage: "water.waves")
                    Label("The ‹ › arrows on the large Home Screen widget", systemImage: "square.grid.2x2")
                }
                .font(.subheadline)
                if !Access.paywallOn {
                    // Beta (William, 27 Dec 2026): everything is open, so no buy buttons.
                    Text("Everything in Premium is free during the beta.").font(.headline)
                } else {
                    ForEach(store.products, id: \.id) { product in
                        Button {
                            Task { busy = true; if (try? await store.buy(product)) == true { dismiss() }; busy = false }
                        } label: {
                            HStack {
                                Text(product.displayName).bold()
                                Spacer()
                                Text(product.displayPrice + (product.subscription?.subscriptionPeriod.unit == .year ? " a year" : product.subscription?.subscriptionPeriod.unit == .month ? " a month" : ""))
                            }
                            .padding()
                            .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.white)
                        }
                        .disabled(busy)
                    }
                    if store.products.isEmpty { Text("Premium isn't available right now. Please try again later.").foregroundStyle(.secondary) }
                    // Key facts shown right before someone subscribes (UK subscription rules, contracts from Jan 2027).
                    // DRAFT wording: the legal pages work replaces it with the agreed text before launch.
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Before you subscribe").bold()
                        Text("• No free trial. You pay when you subscribe.")
                        Text("• Premium renews automatically at the same price, every month or every year, until you cancel.")
                        Text("• Cancel any time in Settings › Apple Account › Subscriptions, or with Manage or cancel Premium below. Premium stays on until the end of the time you've paid for.")
                        Text("• We'll remind you before a yearly plan renews. After a yearly renewal you have 14 days to cancel.")
                    }
                    .font(.footnote)
                    Button("Manage or cancel Premium") { manage = true }.font(.footnote.bold())
                    HStack {
                        Button("Restore purchases") { Task { await store.restore(); if store.isSubscribed { dismiss() } } }
                        Spacer()
                        // The same pages as the first-open agreement (Legal); they must be live before App Review.
                        Link("Terms", destination: Legal.terms)
                        Link("Privacy", destination: Legal.privacy)
                    }
                    .font(.footnote)
                }
                Spacer()
            }
            .padding()
            .foregroundStyle(Theme.navy)
            .background(Theme.tideSchoolYellow.ignoresSafeArea())
            .closeBox { dismiss() }
            .task { await store.loadProducts() }
            .manageSubscriptionsSheet(isPresented: $manage)
        }
    }
}
