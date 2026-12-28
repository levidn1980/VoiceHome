import SwiftUI
import StoreKit

/// One plan card. Built from an App Store product, or from sample data for automatic screenshots.
struct PlanOption: Identifiable {
    let id: String
    let title: String
    let months: Int
    let price: Decimal
    let displayPrice: String
    let periodLabel: String
    let priceFormat: Decimal.FormatStyle.Currency
    let product: Product?

    init(product: Product) {
        let months: Int
        switch product.id {
        case Store.ID.yearly: months = 12
        case Store.ID.sixMonths: months = 6
        default: months = 1
        }
        self.id = product.id
        self.months = months
        self.title = months == 1 ? "1 Month" : "\(months) Months"
        self.price = product.price
        self.displayPrice = product.displayPrice
        self.periodLabel = months == 12 ? "/ year" : months == 6 ? "/ 6 months" : "/ month"
        self.priceFormat = product.priceFormatStyle
        self.product = product
    }

    /// Sample plans, shown only in automatic screenshots (no App Store there).
    init(sampleMonths months: Int, price: Decimal) {
        id = "sample.\(months)"
        self.months = months
        title = months == 1 ? "1 Month" : "\(months) Months"
        self.price = price
        priceFormat = .currency(code: "USD")
        displayPrice = price.formatted(.currency(code: "USD"))
        periodLabel = months == 12 ? "/ year" : months == 6 ? "/ 6 months" : "/ month"
        product = nil
    }

    var perMonth: Decimal { price / Decimal(months) }
}

struct PaywallView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID: String?

    /// Sample prices for automatic screenshots only.
    private let sample = UserDefaults.standard.string(forKey: "screenshotScene") == "paywall"

    private var plans: [PlanOption] {
        if sample {
            return [PlanOption(sampleMonths: 1, price: 1.99),
                    PlanOption(sampleMonths: 6, price: 8.99),
                    PlanOption(sampleMonths: 12, price: 12.99)]
        }
        return store.products.map(PlanOption.init(product:))
    }

    private var monthlyPrice: Decimal? { plans.first { $0.months == 1 }?.price }
    private var bestID: String? { plans.max { $0.months < $1.months }?.id }
    private var selected: PlanOption? { plans.first { $0.id == (selectedID ?? bestID) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    features
                    if store.isPremium && !sample {
                        premiumActive
                    } else if plans.isEmpty {
                        unavailable
                    } else {
                        Text("Get more for less. Choose the plan that works for you.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(plans) { plan in planCard(plan) }
                        buyButton
                    }
                    footer
                }
                .padding(20)
            }
            .background(Color.screenBackground)
            .navigationTitle("Remove Ads")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
            }
            .alert("Voice Home", isPresented: Binding(
                get: { store.message != nil },
                set: { if !$0 { store.message = nil } })) {
                Button("OK") {
                    store.message = nil
                    if store.isPremium { dismiss() }
                }
            } message: {
                Text(store.message ?? "")
            }
            .task { await store.loadProducts() }
        }
    }

    // MARK: Parts

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 76, height: 76)
                .background(Color.rainbowGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .accessibilityHidden(true)
            Text("Voice Home without ads")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 10) {
            feature("nosign", Palette.pink, "No banners, no full-screen ads")
            feature("bolt.fill", Palette.orange, "Routines run without interruptions")
            feature("heart.fill", Palette.purple, "Support an independent developer")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .card()
    }

    private func feature(_ symbol: String, _ color: Color, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(color).frame(width: 24).accessibilityHidden(true)
            Text(text)
        }
    }

    private func planCard(_ plan: PlanOption) -> some View {
        let isSelected = plan.id == selected?.id
        let isBest = plan.id == bestID && plans.count > 1
        let savings: Int? = {
            guard let monthly = monthlyPrice, plan.months > 1, monthly > 0 else { return nil }
            let ratio = NSDecimalNumber(decimal: plan.perMonth / monthly).doubleValue
            let pct = Int(((1 - ratio) * 100).rounded())
            return pct > 0 ? pct : nil
        }()
        let accent = isBest ? Palette.green : Color.primary
        return Button { selectedID = plan.id } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(plan.title).font(.title2.bold()).foregroundStyle(.primary)
                    Spacer()
                    if isBest {
                        Text("BEST VALUE")
                            .font(.subheadline.bold())
                            .foregroundStyle(Palette.green)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Palette.green.opacity(0.14), in: Capsule())
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(plan.displayPrice).font(.system(size: 40, weight: .bold)).foregroundStyle(accent)
                    Text(plan.periodLabel).font(.title3).foregroundStyle(.secondary)
                }
                if let savings {
                    Text("\(plan.perMonth.formatted(plan.priceFormat))/month · Save \(savings)%")
                        .font(.body.weight(isBest ? .semibold : .regular))
                        .foregroundStyle(isBest ? Palette.green : .secondary)
                } else {
                    Text("Flexible monthly access").foregroundStyle(.secondary)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isSelected ? (isBest ? Palette.green : Color.brand) : Color(.separator).opacity(0.4),
                            lineWidth: isSelected ? 3 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var buyButton: some View {
        Button {
            guard let product = selected?.product else { return }
            Task { await store.purchase(product) }
        } label: {
            if store.purchasing {
                ProgressView().tint(.white)
            } else {
                Text("Continue")
            }
        }
        .buttonStyle(PrimaryButtonStyle(gradient: Color.rainbowGradient))
        .disabled(store.purchasing || selected?.product == nil && !sample)
    }

    private var premiumActive: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 40)).foregroundStyle(Palette.green)
            Text("Ads are removed").font(.headline)
            Text("Thank you for supporting Voice Home. You can manage or cancel your subscription in the App Store.")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Link("Manage subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .card()
    }

    private var unavailable: some View {
        VStack(spacing: 10) {
            if store.loadingProducts {
                ProgressView()
            } else {
                Text("Plans aren't available right now. Check your internet connection and try again.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Button("Try again") { Task { await store.loadProducts() } }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .card()
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button("Restore Purchases") { Task { await store.restore() } }
                .font(.subheadline.weight(.semibold))
            Text("Subscriptions renew automatically at the price shown unless cancelled at least 24 hours before the end of the current period. Payment is charged to your Apple ID. Manage or cancel anytime in Settings → your name → Subscriptions.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 16) {
                Link("Terms of Use", destination: AppLinks.terms)
                Link("Privacy Policy", destination: AppLinks.privacy)
            }
            .font(.caption.weight(.semibold))
        }
        .padding(.top, 4)
    }
}
