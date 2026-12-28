import Foundation
import StoreKit

/// "Remove ads" subscriptions, sold through Apple (StoreKit 2).
/// The three products must exist in App Store Connect with exactly these IDs,
/// in one subscription group.
@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    enum ID {
        static let monthly = "com.levidn1980.voicehome.premium.monthly"
        static let sixMonths = "com.levidn1980.voicehome.premium.sixmonths"
        static let yearly = "com.levidn1980.voicehome.premium.yearly"
        static let all = [monthly, sixMonths, yearly]
    }

    /// Products from the App Store, shortest plan first.
    @Published private(set) var products: [Product] = []
    @Published private(set) var loadingProducts = false
    /// True while any "Remove ads" subscription is active. Ads stay off while this is true.
    @Published private(set) var isPremium: Bool
    @Published private(set) var purchasing = false
    @Published var message: String?

    private var updates: Task<Void, Never>?
    private static let cacheKey = "premium.active"

    private init() {
        // Last known state, so ads don't flash on launch for subscribers.
        isPremium = UserDefaults.standard.bool(forKey: Self.cacheKey)
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refreshEntitlements()
            }
        }
        Task {
            await refreshEntitlements()
            await loadProducts()
        }
    }

    func loadProducts() async {
        guard products.isEmpty, !loadingProducts else { return }
        loadingProducts = true
        defer { loadingProducts = false }
        let order = ID.all
        if let loaded = try? await Product.products(for: order) {
            products = loaded.sorted { (order.firstIndex(of: $0.id) ?? 0) < (order.firstIndex(of: $1.id) ?? 0) }
        }
    }

    /// Checks Apple's record of active subscriptions. Call on launch and when the app becomes active.
    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               ID.all.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        isPremium = active
        UserDefaults.standard.set(active, forKey: Self.cacheKey)
    }

    func purchase(_ product: Product) async {
        guard !purchasing else { return }
        purchasing = true
        defer { purchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                    message = isPremium ? "Thank you! Ads are now removed." : nil
                } else {
                    message = "The purchase could not be verified. Please try Restore Purchases."
                }
            case .pending:
                message = "Your purchase is waiting for approval (for example Ask to Buy)."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = "The purchase didn't go through. Please try again."
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
        } catch {
            message = "Couldn't reach the App Store. Please try again."
            return
        }
        await refreshEntitlements()
        message = isPremium ? "Purchases restored. Ads are removed." : "No active subscription was found for this Apple ID."
    }
}
