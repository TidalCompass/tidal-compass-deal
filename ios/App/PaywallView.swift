import SwiftUI
import StoreKit
import ForecastKit

/// Premium (William's name for the paid plan, 30 Dec 2026), opened when someone on the free plan taps ‹ ›, any time ahead,
/// or the "Upgrade to Premium" banner. Apple requires: price and period, auto-renew note, Terms and Privacy links, Restore.
/// UK subscription rules (contracts from Jan 2027): the wording comes from the legal pages thread,
/// /mnt/project-files/legal-pages-paid/premium-screen-wording.md (30 Dec 2026, NOT YET AGREED by William). Prices always
/// come from Apple (displayPrice), never typed in.
struct PaywallView: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var busy = false
    @State private var manage = false
    @State private var bought = false

    private var monthly: Product? { store.products.first { $0.subscription?.subscriptionPeriod.unit == .month } }
    private var yearly: Product? { store.products.first { $0.subscription?.subscriptionPeriod.unit == .year } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Layout (William, 31 Dec 2026): big title, one bold line with the key benefit, the bullets with icons,
                    // a choice of monthly or annual (with the saving), one big Upgrade to Premium button.
                    Text("Upgrade to Premium").padding(.top, 40).font(.largeTitle.bold())
                    Text("See what the sea is forecast to do at your beach, every hour for the next 5 days.")
                        .font(.title3.bold())
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Step through every hour of the next 5 days", systemImage: "clock")
                        Label("Tides, tidal streams, wind and swell in the 3D view for any of those hours", systemImage: "water.waves")
                        Label("The ‹ › arrows on the large Home Screen widget", systemImage: "square.grid.2x2")
                    }
                    .font(.body)
                    Text("Live conditions stay free.").font(.subheadline)
                    if !Access.paywallOn {
                        // Beta (William, 27 Dec 2026): everything is open, so no buy buttons.
                        Text("Everything in Premium is free during the beta.").font(.headline)
                    } else if store.products.isEmpty {
                        Text("Premium isn't available right now. Please try again later.").foregroundStyle(.secondary)
                    } else {
                        VStack(spacing: 10) {
                            // Annual first, ticked and marked Best value: it carries people through the winter (William, 31 Dec 2026).
                            if let y = yearly { planCard(y, title: "Annual", per: "a year", note: saving(y), badge: "Best value") }
                            if let m = monthly { planCard(m, title: "Monthly", per: "a month", note: nil, badge: nil) }
                        }
                        if let p = chosen {
                            // The button must make clear that tapping it means paying (UK rules): the amount sits in the button.
                            Button {
                                Task { busy = true; if (try? await store.buy(p)) == true { bought = true }; busy = false }
                            } label: {
                                VStack(spacing: 2) {
                                    Text("Upgrade to Premium").font(.title3.bold())
                                    Text("Pay \(p.displayPrice) \(per(p)), renews automatically").font(.footnote)
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 16)
                                .background(Theme.navy, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white)
                            }
                            .disabled(busy)
                        }
                        // Section 2: in full, on the same screen as the button, never behind a link or folded away.
                        BeforeYouSubscribe(monthly: monthly, yearly: yearly)
                        VStack(alignment: .leading, spacing: 10) {
                            Link("Full terms, including your right to cancel", destination: Legal.terms)
                            Link("Privacy policy", destination: Legal.privacy)
                            Button("Restore purchases") { Task { await store.restore(); if store.isSubscribed { dismiss() } } }
                            Button("Manage or cancel Premium") { manage = true }
                        }
                        .font(.footnote.bold())
                    }
                }
                .padding()
            }
            .foregroundStyle(Theme.navy)
            .tint(Theme.navy)
            .background(Theme.tideSchoolYellow.ignoresSafeArea())
            .closeBox(fill: Theme.tideSchoolYellow) { dismiss() }   // filled so content scrolling past never shows through
            .task { await store.loadProducts() }
            .manageSubscriptionsSheet(isPresented: $manage)
            .fullScreenCover(isPresented: $bought, onDismiss: { dismiss() }) { PremiumOnView() }
        }
    }

    /// Annual is picked first (better value); tapping a card chooses it.
    @State private var pick: String?
    private var chosen: Product? {
        if let id = pick, let p = store.products.first(where: { $0.id == id }) { return p }
        return yearly ?? monthly
    }
    private func per(_ p: Product) -> String { p.subscription?.subscriptionPeriod.unit == .year ? "a year" : "a month" }

    /// "Save £17.89 (37%) on 12 months of monthly" from Apple's own prices.
    private func saving(_ y: Product) -> String? {
        guard let m = monthly else { return nil }
        let twelve = m.price * 12, save = twelve - y.price
        guard save > 0 else { return nil }
        let pct = Int((NSDecimalNumber(decimal: save / twelve).doubleValue * 100).rounded())
        return "Save \(save.formatted(y.priceFormatStyle)) (\(pct)%) · about \((y.price / 12).formatted(y.priceFormatStyle)) a month"
    }

    private func planCard(_ p: Product, title: String, per: String, note: String?, badge: String?) -> some View {
        let on = chosen?.id == p.id
        return Button { pick = p.id } label: {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: on ? "largecircle.fill.circle" : "circle").font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(title).bold()
                        if let badge {
                            Text(badge).font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Theme.navy, in: Capsule()).foregroundStyle(Theme.tideSchoolYellow)
                        }
                    }
                    if let note { Text(note).font(.footnote) }
                }
                Spacer()
                Text("\(p.displayPrice) \(per)").font(.title3.bold())
            }
            .padding(14)
            .background(on ? Color.white : Color.white.opacity(0.45), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.navy, lineWidth: on ? 2.5 : 1))
        }
        .buttonStyle(.plain)
    }
}

/// "Before you subscribe" (premium-screen-wording.md section 2), also part of the copy people can keep.
struct BeforeYouSubscribe: View {
    let monthly: Product?
    let yearly: Product?
    static func lines(monthly: String, yearly: String) -> [(String, String)] {
        [("What you pay:", "\(monthly) every month or \(yearly) every year, starting today. That first payment is the least you can pay. There's no free trial."),
         ("It renews automatically", "every month or every year until you cancel."),
         ("Cancelling:", "tap Manage or cancel Premium on this screen, or go to Settings on your iPhone, tap your name, then Subscriptions. Cancel at least 24 hours before the renewal date to avoid the next payment. You keep Premium until the end of the time you've paid for."),
         ("14 days to change your mind:", "cancel within 14 days of subscribing and ask Apple for a full refund. You also get 14 days after each yearly renewal, when Apple can keep the cost of the days you've had."),
         ("Reminders:", "Apple reminds you before you're charged again. Monthly: about every six months, 14 to 30 days before the last day to cancel. Yearly: twice, 30 to 40 days before and again 5 to 10 days before."),
         ("Price changes:", "we may change the price. Apple tells you at least 30 days before, and you can cancel first.")]
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Before you subscribe").font(.headline)
            let lines = Self.lines(monthly: monthly?.displayPrice ?? "", yearly: yearly?.displayPrice ?? "")
            ForEach(lines.indices, id: \.self) { i in
                Text("• **\(lines[i].0)** \(lines[i].1)")
            }
            Text("Sold by Tidal Compass Ltd. Apple takes the payment.")
        }
        .font(.footnote)
    }
}

/// The plain-text copy of the subscription that people can save or share (the law wants a copy they can keep).
enum PremiumDetails {
    static let seller = "Tidal Compass Ltd, 32 The Beach, Walmer, Kent CT14 7HN, enquiries@tidalcompass.com"

    static func summary(_ plan: SubscriptionStore.Plan, price: String) -> [String] {
        let d = { (x: Date) in x.formatted(date: .long, time: .omitted) }
        let what = "Premium \(plan.yearly ? "Yearly" : "Monthly") for \(price) \(plan.yearly ? "a year" : "a month")"
        var out = [plan.firstPayment ? "You've subscribed to \(what), starting \(d(plan.purchased))."
                                     : "You're subscribed to \(what), last paid on \(d(plan.purchased))."]
        if let e = plan.ends { out.append(plan.willRenew ? "It renews on \(d(e)) unless you cancel." : "It's cancelled. It stays on until \(d(e)) and won't renew.") }
        if plan.inChangeMind {
            out.append(plan.firstPayment ? "You can cancel by \(d(plan.changeMindUntil)) for a full refund."
                                         : "You can cancel by \(d(plan.changeMindUntil)) for a refund, less the cost of the days you've had.")
        }
        return out
    }

    static func text(_ plan: SubscriptionStore.Plan, products: [Product]) -> String {
        let m = products.first { $0.subscription?.subscriptionPeriod.unit == .month }?.displayPrice ?? ""
        let y = products.first { $0.subscription?.subscriptionPeriod.unit == .year }?.displayPrice ?? ""
        let price = plan.yearly ? y : m
        var t = ["3D Beach Forecast: Premium", ""] + summary(plan, price: price) + ["", "Before you subscribe"]
        t += BeforeYouSubscribe.lines(monthly: m, yearly: y).map { "• \($0.0) \($0.1)" }
        t += ["", "Full terms, including your right to cancel (version \(Legal.version)): \(Legal.terms.absoluteString)",
              "Privacy policy: \(Legal.privacy.absoluteString)", "", "Sold by \(seller). Apple takes the payment."]
        return t.joined(separator: "\n")
    }
}

/// Shown once straight after subscribing (section 3); the same details stay under ☰ > Settings and terms > Your Premium.
struct PremiumOnView: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Premium is on").font(.largeTitle.bold()).padding(.top, 40)
                if let plan = store.plan {
                    let price = store.products.first { $0.id == plan.productID }?.displayPrice ?? ""
                    ForEach(PremiumDetails.summary(plan, price: price), id: \.self) { Text($0) }
                    if !price.isEmpty { ShareLink(item: PremiumDetails.text(plan, products: store.products)) {
                        Text("Save or share these details").bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                    } }
                }
                Button { dismiss() } label: {
                    Text("Done").bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.navy, lineWidth: 2))
                }
            }
            .padding()
        }
        .foregroundStyle(Theme.navy).tint(Theme.navy)
        .background(Theme.tideSchoolYellow.ignoresSafeArea())
        .closeBox { dismiss() }
    }
}

/// ☰ > Settings and terms > Your Premium (section 4): two buttons, no survey or offer in the way.
struct YourPremiumView: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var manage = false
    @State private var refund = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Your Premium").font(.largeTitle.bold()).padding(.top, 40)
                if let plan = store.plan {
                    let price = store.products.first { $0.id == plan.productID }?.displayPrice ?? ""
                    if !plan.willRenew, let e = plan.ends {
                        Text("**Premium is cancelled.** It stays on until \(e.formatted(date: .long, time: .omitted)) and won't renew. You won't be charged again.")
                    }
                    ForEach(PremiumDetails.summary(plan, price: price), id: \.self) { Text($0) }
                    if !price.isEmpty { ShareLink("Save or share these details", item: PremiumDetails.text(plan, products: store.products)).bold() }
                } else if store.refunded {
                    Text("Premium has ended and Apple is refunding you.")
                } else {
                    Text("You're on the free plan: live conditions are free.")
                }
                button("Manage or cancel Premium") { manage = true }
                if store.plan != nil {
                    button("Ask for a refund") { refund = true }
                    Text("If you've subscribed or your yearly plan has renewed in the last 14 days, you can also use Withdraw Transaction in your Apple Account's Purchase History. If Apple can't sort it out, email enquiries@tidalcompass.com and we will.")
                        .font(.footnote)
                }
            }
            .padding()
        }
        .foregroundStyle(Theme.navy).tint(Theme.navy)
        .background(Theme.tideSchoolYellow.ignoresSafeArea())
        .closeBox { dismiss() }
        .task { await store.loadProducts(); await store.refreshEntitlement() }
        .manageSubscriptionsSheet(isPresented: $manage)
        .refundRequestSheet(for: store.plan?.transactionID ?? 0, isPresented: $refund) { _ in Task { await store.refreshEntitlement() } }
    }
    private func button(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
        }
    }
}
