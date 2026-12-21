import SwiftUI
import StoreKit

/// Subscribe prompt, opened when a non-subscriber taps ‹ › or any time ahead.
/// Wording is a placeholder for William. Apple requires: price and period, auto-renew note, Terms and Privacy links, Restore.
struct PaywallView: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var busy = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("See what's coming").font(.title2.bold())
                Text("Live conditions are free. Subscribe to step through the forecast hour by hour: tidal streams, wind, swell and tide for the days ahead.")
                ForEach(store.products, id: \.id) { product in
                    Button {
                        Task { busy = true; if (try? await store.buy(product)) == true { dismiss() }; busy = false }
                    } label: {
                        HStack {
                            Text(product.displayName).bold()
                            Spacer()
                            Text(product.displayPrice)
                        }
                        .padding()
                        .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                    }
                    .disabled(busy)
                }
                if store.products.isEmpty { Text("Subscriptions aren't available right now.").foregroundStyle(.secondary) }
                Text("Subscriptions renew automatically until cancelled in Settings › Apple Account › Subscriptions.")
                    .font(.footnote)
                HStack {
                    Button("Restore purchases") { Task { await store.restore(); if store.isSubscribed { dismiss() } } }
                    Spacer()
                    // TODO before submission: real Terms of Use and Privacy Policy pages.
                    Link("Terms", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    Link("Privacy", destination: URL(string: "https://tidalcompass.github.io/tidal-compass-deal/")!)
                }
                .font(.footnote)
                Spacer()
            }
            .padding()
            .foregroundStyle(Theme.navy)
            .background(Theme.tideSchoolYellow.ignoresSafeArea())
            .toolbar { Button("Close") { dismiss() } }
        }
    }
}
