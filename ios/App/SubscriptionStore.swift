import Foundation
import Observation
import StoreKit
import ForecastKit

/// Subscriptions with StoreKit 2 (no server needed: Apple signs every transaction).
/// Freemium (William, 19 Dec 2026): free = live "now" only; any forecast ahead needs a subscription. No free trial.
/// Product IDs must match App Store Connect exactly (and App/Configuration.storekit for testing in Xcode).
@MainActor
@Observable
final class SubscriptionStore {
    static let productIDs = ["com.tidalcompass.beachforecast.monthly", "com.tidalcompass.beachforecast.yearly"]

    private(set) var products: [Product] = []
    private(set) var isSubscribed = false
    /// The Apple offer the subscription was started with (a sponsor's offer code), so the banner can name the sponsor.
    private(set) var offerID: String?
    private var updates: Task<Void, Never>?

    func start() async {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.refreshEntitlement()
            }
        }
        await loadProducts()
        await refreshEntitlement()
    }

    /// Prices from Apple, asked for only while there are none: at launch, when the app comes back to the front and when the
    /// paywall opens, so opening the app without a signal doesn't leave subscriptions unavailable until a restart.
    func loadProducts() async {
        guard products.isEmpty, let found = try? await Product.products(for: Self.productIDs), !found.isEmpty else { return }
        products = found.sorted { $0.price < $1.price }
    }

    func refreshEntitlement() async {
        var active = false, offer: String?
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, Self.productIDs.contains(t.productID), t.revocationDate == nil {
                active = true
                offer = offer ?? t.offerID
            }
        }
        isSubscribed = active
        offerID = offer
        UserDefaults(suiteName: ForecastClient.appGroup)?.set(active, forKey: "subscribed")   // the widget's ‹ › arrows
    }

    /// Returns true when the purchase went through.
    func buy(_ product: Product) async throws -> Bool {
        switch try await product.purchase() {
        case .success(.verified(let t)):
            await t.finish()
            await refreshEntitlement()
            return true
        default:
            return false
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlement()
    }
}
