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
    /// The plan in force, for "Premium is on", Your Premium and the refund sheet (UK subscription rules, legal pages thread 30 Dec 2026).
    private(set) var plan: Plan?
    /// Apple has refunded the latest Premium payment ("Premium has ended and Apple is refunding you").
    private(set) var refunded = false
    private var updates: Task<Void, Never>?

    struct Plan {
        let productID: String
        let yearly: Bool
        let transactionID: UInt64
        /// The latest payment: a new subscription (`firstPayment`, Transaction.reason .purchase, which also covers someone
        /// coming back after a gap) or a renewal.
        let purchased: Date
        let firstPayment: Bool
        let ends: Date?
        let willRenew: Bool
        /// The 14 days to change your mind count from the day after the payment (premium-screen-wording.md section 3).
        /// Full refund after subscribing; after a YEARLY renewal a refund less the days used; none after a monthly renewal.
        var hasChangeMind: Bool { firstPayment || yearly }
        var changeMindUntil: Date { Calendar.current.date(byAdding: .day, value: 14, to: purchased) ?? purchased }
        var inChangeMind: Bool { hasChangeMind && Date() <= Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: changeMindUntil))! }
    }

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
        var active = false, offer: String?, found: Plan?
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, Self.productIDs.contains(t.productID), t.revocationDate == nil {
                active = true
                offer = offer ?? t.offerID
                var renews = true
                if let st = await t.subscriptionStatus, case .verified(let r) = st.renewalInfo { renews = r.willAutoRenew }
                found = Plan(productID: t.productID, yearly: t.productID.hasSuffix(".yearly"), transactionID: t.id,
                             purchased: t.purchaseDate, firstPayment: t.reason == .purchase, ends: t.expirationDate, willRenew: renews)
            }
        }
        var wasRefunded = false
        if !active {
            for id in Self.productIDs {
                if case .verified(let t)? = await Transaction.latest(for: id), t.revocationDate != nil { wasRefunded = true }
            }
        }
        isSubscribed = active
        offerID = offer
        plan = found
        refunded = wasRefunded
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
